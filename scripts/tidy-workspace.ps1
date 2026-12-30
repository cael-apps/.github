[CmdletBinding()]
param(
    [string]$WorkspaceRoot = "",
    [switch]$Release,
    [switch]$Look,
    [string[]]$Exclude = @()
)

$ErrorActionPreference = "Stop"

if (-not $WorkspaceRoot) {
    $WorkspaceRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
}

function Get-DirSizeBytes {
    param([string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) { return [int64]0 }
    $sum = (Get-ChildItem -LiteralPath $Path -Recurse -File -Force -ErrorAction SilentlyContinue | Measure-Object -Property Length -Sum).Sum
    if ($null -eq $sum) { return [int64]0 }
    return [int64]$sum
}

function Find-WorkingPython {
    foreach ($candidate in @("python", "python3", "py")) {
        $cmd = Get-Command $candidate -ErrorAction SilentlyContinue
        if (-not $cmd) { continue }
        try {
            $testArgs = if ($candidate -eq "py") { @("-3", "-c", "import sys") } else { @("-c", "import sys") }
            & $cmd.Source @testArgs 2>$null | Out-Null
            if ($LASTEXITCODE -eq 0) {
                return @{ Source = $cmd.Source; Prefix = $(if ($candidate -eq "py") { @("-3") } else { @() }) }
            }
        } catch {
            continue
        }
    }
    throw "No working Python 3 interpreter found on PATH."
}

$py = Find-WorkingPython
$repos = Get-ChildItem -LiteralPath $WorkspaceRoot -Directory | Sort-Object Name
$totalBefore = [int64]0
$totalAfter = [int64]0
$tidyArgs = @()
if ($Release) { $tidyArgs += "--release" }
if ($Look) { $tidyArgs += "--look" }

foreach ($repo in $repos) {
    if ($Exclude -contains $repo.Name) { continue }
    $scriptPath = Join-Path $repo.FullName "scripts\tidy_builds.py"
    $targetPath = Join-Path $repo.FullName "target"
    $cacheTag = Join-Path $targetPath "CACHEDIR.TAG"
    if (-not (Test-Path -LiteralPath $scriptPath) -or -not (Test-Path -LiteralPath $cacheTag)) {
        continue
    }
    $before = Get-DirSizeBytes -Path $targetPath
    $totalBefore += $before
    Write-Host "=== $($repo.Name) (before: $([math]::Round($before / 1GB, 2)) GB) ==="
    $pyPrefix = $py.Prefix
    & $py.Source @pyPrefix -I $scriptPath @tidyArgs
    $after = if ($Look) { $before } else { Get-DirSizeBytes -Path $targetPath }
    $totalAfter += $after
    if (-not $Look) {
        Write-Host "    after: $([math]::Round($after / 1GB, 2)) GB (saved $([math]::Round(($before - $after) / 1GB, 2)) GB)"
    }
}

Write-Host ""
Write-Host ("Total before: {0:N2} GB" -f ($totalBefore / 1GB))
if (-not $Look) {
    $afterGb = $totalAfter / 1GB
    $savedGb = ($totalBefore - $totalAfter) / 1GB
    Write-Host ("Total after:  {0:N2} GB (reclaimed {1:N2} GB)" -f $afterGb, $savedGb)
}
