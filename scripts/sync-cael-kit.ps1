[CmdletBinding()]
param(
    [string]$Tag = "",
    [string[]]$Repos = @(),
    [switch]$Check,
    [string]$WorkspaceRoot = ""
)

$ErrorActionPreference = "Stop"

if (-not $WorkspaceRoot) {
    $WorkspaceRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
}

$kitDir = Join-Path $WorkspaceRoot "cael-kit"
$kitCargo = Join-Path $kitDir "Cargo.toml"

if (-not (Test-Path $kitCargo)) {
    throw "Could not find cael-kit at $kitCargo"
}

if (-not $Tag) {
    $kitCargoText = [System.IO.File]::ReadAllText($kitCargo)
    if ($kitCargoText -match '(?m)^version\s*=\s*"([^"]+)"') {
        $Tag = "v$($Matches[1])"
    } else {
        throw "Could not parse workspace version from $kitCargo"
    }
}

if ($Tag -notmatch '^v[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.-]+)?$') {
    throw "Invalid cael-kit tag: $Tag"
}

$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$kitUrlRegex = [regex]'git\s*=\s*"https://github\.com/cael-apps/cael-kit(?:\.git)?"'
$tagRegex = [regex]'(git\s*=\s*"https://github\.com/cael-apps/cael-kit(?:\.git)?"[^\r\n]*?\btag\s*=\s*")v[^"]+(")'
$vendoredFiles = @("base-tokens.css", "chrome.css", "chrome.js", "i18n.js")
$kitConf = Join-Path $kitDir "scripts\ci\cael_ui_conformance.py"
$kitAssetsDir = Join-Path $kitDir "crates\cael-ui\assets"

function Get-FileHashHex {
    param([string]$Path)
    return (Get-FileHash -Algorithm SHA256 -Path $Path).Hash.ToLowerInvariant()
}

function Get-CargoFilesForApp {
    param([string]$AppDir)
    $list = [System.Collections.Generic.List[string]]::new()
    $rootCargo = Join-Path $AppDir "Cargo.toml"
    if (Test-Path $rootCargo) { $list.Add($rootCargo) }
    $cratesDir = Join-Path $AppDir "crates"
    if (Test-Path $cratesDir) {
        Get-ChildItem -Path $cratesDir -Directory | ForEach-Object {
            $c = Join-Path $_.FullName "Cargo.toml"
            if (Test-Path $c) { $list.Add($c) }
        }
    }
    $appCargo = Join-Path $AppDir "app\Cargo.toml"
    if (Test-Path $appCargo) { $list.Add($appCargo) }
    return $list
}

if ($Repos.Count -gt 0) {
    $apps = @($Repos)
} else {
    $discovered = [System.Collections.Generic.List[string]]::new()
    Get-ChildItem -Directory -Path $WorkspaceRoot | Sort-Object Name | ForEach-Object {
        if ($_.Name -eq ".github" -or $_.Name -eq "cael-kit") { return }
        foreach ($cf in (Get-CargoFilesForApp $_.FullName)) {
            $text = [System.IO.File]::ReadAllText($cf)
            if ($kitUrlRegex.IsMatch($text)) {
                $discovered.Add($_.Name)
                break
            }
        }
    }
    $apps = $discovered.ToArray()
}

$rows = [System.Collections.Generic.List[pscustomobject]]::new()
$hasDrift = $false
$kitConfHash = if (Test-Path $kitConf) { Get-FileHashHex $kitConf } else { "" }

foreach ($app in $apps) {
    $appDir = Join-Path $WorkspaceRoot $app
    if (-not (Test-Path $appDir)) {
        $rows.Add([pscustomobject]@{
            App = $app
            CargoTag = "MISSING_REPO"
            Conformance = "-"
            VendoredUI = "-"
            Status = "DRIFT"
        })
        $hasDrift = $true
        continue
    }

    $cargoFiles = Get-CargoFilesForApp $appDir
    $foundTags = [System.Collections.Generic.HashSet[string]]::new()
    $tagChanged = 0

    foreach ($cf in $cargoFiles) {
        $text = [System.IO.File]::ReadAllText($cf)
        $tagMatches = $tagRegex.Matches($text)
        foreach ($m in $tagMatches) {
            $oldTag = $m.Value -replace '^.*\btag\s*=\s*"([^"]+)".*$', '$1'
            if ($Check) {
                [void]$foundTags.Add($oldTag)
            }
        }
        if (-not $Check -and $tagMatches.Count -gt 0) {
            $updated = $tagRegex.Replace($text, ('${1}' + $Tag + '${2}'))
            if ($updated -ne $text) {
                [System.IO.File]::WriteAllText($cf, $updated, $utf8NoBom)
                $tagChanged += $tagMatches.Count
            }
            [void]$foundTags.Add($Tag)
        }
    }

    $tagSummary = if ($foundTags.Count -eq 0) { "none" } else { (@($foundTags) | Sort-Object) -join "," }
    $tagOk = ($foundTags.Count -gt 0) -and ($foundTags.Count -eq 1) -and ($foundTags.Contains($Tag))

    $appConf = Join-Path $appDir "scripts\ci\cael_ui_conformance.py"
    $confStatus = "n/a"
    $confOk = $true
    if ((Test-Path $kitConf) -and (Test-Path $appConf)) {
        $appConfHash = Get-FileHashHex $appConf
        if ($appConfHash -eq $kitConfHash) {
            $confStatus = "ok"
        } elseif ($Check) {
            $confStatus = "DRIFT"
            $confOk = $false
        } else {
            Copy-Item -Force $kitConf $appConf
            $confStatus = "synced"
        }
    }

    $uiDir = Join-Path $appDir "app\ui"
    $uiStatus = "n/a"
    $uiOk = $true
    if (Test-Path (Join-Path $uiDir "chrome.js")) {
        $driftedUi = [System.Collections.Generic.List[string]]::new()
        $syncedUi = [System.Collections.Generic.List[string]]::new()
        foreach ($vf in $vendoredFiles) {
            $src = Join-Path $kitAssetsDir $vf
            $dst = Join-Path $uiDir $vf
            if (-not (Test-Path $src)) { continue }
            $srcHash = Get-FileHashHex $src
            $dstHash = if (Test-Path $dst) { Get-FileHashHex $dst } else { "" }
            if ($srcHash -ne $dstHash) {
                if ($Check) {
                    $driftedUi.Add($vf)
                } else {
                    Copy-Item -Force $src $dst
                    $syncedUi.Add($vf)
                }
            }
        }
        if ($driftedUi.Count -gt 0) {
            $uiStatus = "DRIFT($($driftedUi -join ','))"
            $uiOk = $false
        } elseif ($syncedUi.Count -gt 0) {
            $uiStatus = "synced($($syncedUi.Count))"
        } else {
            $uiStatus = "ok"
        }
    }

    $status = if ($tagOk -and $confOk -and $uiOk) { "OK" } else { "DRIFT" }
    if ($status -eq "DRIFT") { $hasDrift = $true }
    $rows.Add([pscustomobject]@{
        App = $app
        CargoTag = if ($tagChanged -gt 0) { "$Tag (updated $tagChanged)" } else { $tagSummary }
        Conformance = $confStatus
        VendoredUI = $uiStatus
        Status = $status
    })
}

Write-Host "Target cael-kit tag: $Tag (repos: $($apps -join ', '))"
$rows | Format-Table -AutoSize

if ($Check -and $hasDrift) {
    exit 1
}
if (-not $Check) {
    Write-Host "Sync complete. Run cargo fetch/test in each updated app to refresh Cargo.lock and verify."
}
