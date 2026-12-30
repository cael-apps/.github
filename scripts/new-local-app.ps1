[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [string]$Tool,
    [Parameter(Mandatory = $true)]
    [string]$Description,
    [string]$WorkspaceRoot = (Split-Path -Parent (Split-Path -Parent $PSScriptRoot)),
    [string]$TemplatePath = "",
    [switch]$ScaffoldOnly,
    [switch]$SkipPull,
    [switch]$NoGitInit,
    [switch]$DryRun
)

$ErrorActionPreference = "Stop"

# Validate inputs before any filesystem or git operations.
if ($Tool -cnotmatch '^[A-Z][A-Za-z0-9]*$') {
    throw "Tool name must be PascalCase alphanumeric starting with an uppercase letter (e.g. Notes)."
}
if ($Tool -ieq "Template") {
    throw "Tool name 'Template' is reserved to protect cael-app-template."
}

$cleanDesc = $Description.Trim()
if ([string]::IsNullOrWhiteSpace($cleanDesc)) {
    throw "Description must not be empty."
}
if ([regex]::IsMatch($cleanDesc, '[\x00-\x1F\x7F]') -or
    [regex]::IsMatch($cleanDesc, '[\u061C\u200E\u200F\u202A-\u202E\u2066-\u2069]')) {
    throw "Description must not contain control or BiDi override characters."
}

$resolvedWorkspace = [System.IO.Path]::GetFullPath($WorkspaceRoot)
if ([string]::IsNullOrWhiteSpace($TemplatePath)) {
    $resolvedTemplate = Join-Path $resolvedWorkspace "cael-app-template"
} else {
    $resolvedTemplate = [System.IO.Path]::GetFullPath($TemplatePath)
}

$display = "Cael$Tool"
$slug = "cael$($Tool.ToLowerInvariant())"
$destDir = Join-Path $resolvedWorkspace $slug

if (Test-Path -LiteralPath $destDir) {
    throw "Destination already exists: $destDir (refusing to overwrite)."
}

# Ensure template exists and is up to date (unless -SkipPull is set).
$templateGitDir = Join-Path $resolvedTemplate ".git"
if (-not (Test-Path -LiteralPath $resolvedTemplate)) {
    if ($SkipPull) {
        throw "Template path not found: $resolvedTemplate. Remove -SkipPull to clone it or pass -TemplatePath."
    }
    if ($DryRun) {
        Write-Host "[DryRun] Would clone https://github.com/cael-apps/cael-app-template.git -> $resolvedTemplate"
        Write-Host "[DryRun] Destination: $destDir"
        Write-Host "[DryRun] Mode: $(if ($ScaffoldOnly) { 'ScaffoldOnly' } else { 'Full' })"
        exit 0
    }
    Write-Host "Cloning cael-app-template into $resolvedTemplate..."
    git clone "https://github.com/cael-apps/cael-app-template.git" $resolvedTemplate
    if ($LASTEXITCODE -ne 0) {
        throw "Failed to clone cael-app-template into $resolvedTemplate."
    }
} elseif ((Test-Path -LiteralPath $templateGitDir) -and (-not $SkipPull)) {
    $dirty = git -C $resolvedTemplate status --porcelain
    if ($LASTEXITCODE -ne 0) {
        throw "Failed to check git status of template at $resolvedTemplate."
    }
    if ($dirty) {
        Write-Warning "Template repo has uncommitted changes; skipping git pull to avoid clobbering local edits."
    } else {
        Write-Host "Updating template repo ($resolvedTemplate)..."
        git -C $resolvedTemplate pull --ff-only
        if ($LASTEXITCODE -ne 0) {
            throw "Failed to pull latest cael-app-template. Pass -SkipPull to scaffold offline from the current local template copy."
        }
    }
}

# Enumerate clean file list from template (git ls-files when available).
$relFiles = [System.Collections.Generic.List[string]]::new()
if (Test-Path -LiteralPath $templateGitDir) {
    $tracked = git -C $resolvedTemplate ls-files
    if ($LASTEXITCODE -ne 0) {
        throw "Failed to list tracked files in $resolvedTemplate."
    }
    foreach ($line in $tracked) {
        if (-not [string]::IsNullOrWhiteSpace($line)) {
            $relFiles.Add(($line -replace '\\', '/'))
        }
    }
} else {
    $templatePrefix = $resolvedTemplate.TrimEnd('\', '/') + [System.IO.Path]::DirectorySeparatorChar
    $stack = [System.Collections.Generic.Stack[string]]::new()
    $stack.Push($resolvedTemplate)
    while ($stack.Count -gt 0) {
        $dir = $stack.Pop()
        foreach ($entry in (Get-ChildItem -LiteralPath $dir -Force)) {
            if ($entry.Attributes -band [System.IO.FileAttributes]::ReparsePoint) {
                continue
            }
            if ($entry.PSIsContainer) {
                if ($entry.Name -in @(".git", "target", "dist", "__pycache__")) {
                    continue
                }
                $stack.Push($entry.FullName)
            } else {
                $rel = $entry.FullName.Substring($templatePrefix.Length) -replace '\\', '/'
                if ($rel -eq ".cargo/config.toml") {
                    continue
                }
                $relFiles.Add($rel)
            }
        }
    }
}

$filtered = [System.Collections.Generic.List[string]]::new()
foreach ($rel in $relFiles) {
    if ($rel.StartsWith("/") -or ($rel -split '/') -contains "..") {
        throw "Unsafe relative path in template: $rel"
    }
    if ($ScaffoldOnly) {
        if ($rel -match '^(src|assets|tests|examples|ui-test|locales|packaging)/' -or
            $rel -match '^(Cargo\.toml|Cargo\.lock|build\.rs)$') {
            continue
        }
    }
    $filtered.Add($rel)
}

$modeLabel = if ($ScaffoldOnly) { "ScaffoldOnly" } else { "Full" }
if ($DryRun) {
    Write-Host "[DryRun] Source template : $resolvedTemplate"
    Write-Host "[DryRun] Destination     : $destDir"
    Write-Host "[DryRun] App identity    : $display ($slug)"
    Write-Host "[DryRun] Mode            : $modeLabel"
    Write-Host "[DryRun] Files to copy   : $($filtered.Count)"
    exit 0
}

if (-not (Test-Path -LiteralPath $resolvedWorkspace)) {
    New-Item -ItemType Directory -Force -Path $resolvedWorkspace | Out-Null
}

$createdDest = $false
try {
    New-Item -ItemType Directory -Path $destDir | Out-Null
    $createdDest = $true

    $resolvedTemplateRoot = [System.IO.Path]::GetFullPath($resolvedTemplate).TrimEnd('\', '/') + [System.IO.Path]::DirectorySeparatorChar
    $resolvedDestRoot = [System.IO.Path]::GetFullPath($destDir).TrimEnd('\', '/') + [System.IO.Path]::DirectorySeparatorChar

    foreach ($rel in $filtered) {
        $winRel = $rel -replace '/', '\'
        $srcFile = [System.IO.Path]::GetFullPath((Join-Path $resolvedTemplate $winRel))
        $dstFile = [System.IO.Path]::GetFullPath((Join-Path $destDir $winRel))
        if (-not $srcFile.StartsWith($resolvedTemplateRoot, [System.StringComparison]::OrdinalIgnoreCase)) {
            throw "Source path escaped template root: $rel"
        }
        if (-not $dstFile.StartsWith($resolvedDestRoot, [System.StringComparison]::OrdinalIgnoreCase)) {
            throw "Destination path escaped target root: $rel"
        }
        $item = Get-Item -LiteralPath $srcFile -Force
        if ($item.Attributes -band [System.IO.FileAttributes]::ReparsePoint) {
            continue
        }
        $dstParent = Split-Path -Parent $dstFile
        if (-not (Test-Path -LiteralPath $dstParent)) {
            New-Item -ItemType Directory -Force -Path $dstParent | Out-Null
        }
        Copy-Item -LiteralPath $srcFile -Destination $dstFile -Force
    }

    $initScript = Join-Path $destDir "scripts\init-template.ps1"
    powershell -NoProfile -ExecutionPolicy Bypass -File $initScript -Tool $Tool -Description $cleanDesc
    if ($LASTEXITCODE -ne 0) {
        throw "init-template.ps1 failed with exit code $LASTEXITCODE."
    }

    if (-not $NoGitInit) {
        git -C $destDir init -b main
        if ($LASTEXITCODE -ne 0) {
            throw "git init -b main failed with exit code $LASTEXITCODE."
        }
        $setupScript = Join-Path $destDir "scripts\setup-local.ps1"
        powershell -NoProfile -ExecutionPolicy Bypass -File $setupScript
        if ($LASTEXITCODE -ne 0) {
            throw "setup-local.ps1 failed with exit code $LASTEXITCODE."
        }
    }
} catch {
    if ($createdDest -and (Test-Path -LiteralPath $destDir)) {
        Remove-Item -Recurse -Force -LiteralPath $destDir
    }
    throw
}

Write-Host ""
Write-Host "Scaffolded $display ($slug) [$modeLabel, $($filtered.Count) files] at $destDir"
Write-Host "Next steps:"
if ($ScaffoldOnly) {
    Write-Host "  1. Add your app source/manifests, then tailor .github\workflows\ci.yml, release.yml, and .forgejo\workflows\ci.yml."
    Write-Host "  2. Remove .github\workflows\sync-cael-kit.yml if this app does not depend on cael-kit."
    Write-Host "  3. When ready to publish:"
} else {
    Write-Host "  1. Replace assets\icon-source.png with your 1024x1024 icon and run scripts\generate-icon.ps1 -EmitLinuxPng."
    Write-Host "  2. When ready to publish:"
}
Write-Host "     Set-Location $(Join-Path $resolvedWorkspace '.github')"
Write-Host "     powershell -ExecutionPolicy Bypass -File scripts\bootstrap-repo.ps1 -CreateRepo -Repo $slug -Description `"$cleanDesc`" -Topics `"rust,windows,linux,offline`""
