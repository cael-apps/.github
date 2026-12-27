[CmdletBinding()]
param(
    [string]$Org = "cael-apps",
    [string[]]$Repos = @(".github", "cael-kit", "caeldir", "caeljson", "caelcsv", "caelmark", "caelbit")
)

$ErrorActionPreference = "Stop"

$labels = @(
    @{ Name = "localization"; Color = "0075ca"; Description = "Translation fix, RTL/plural issue, or locale request" },
    @{ Name = "theme"; Color = "5319e7"; Description = "Color theme request or contrast improvement" },
    @{ Name = "font"; Color = "0e8a16"; Description = "Bundled or fallback font request" },
    @{ Name = "needs-template"; Color = "d93f0b"; Description = "Issue needs required template fields before triage" }
)

foreach ($repo in $Repos) {
    Write-Host "Syncing issue template labels on $Org/$repo..."
    foreach ($label in $labels) {
        gh label create $label.Name `
            --repo "$Org/$repo" `
            --color $label.Color `
            --description $label.Description `
            --force | Out-Null
        if ($LASTEXITCODE -ne 0) {
            throw "Failed to upsert label '$($label.Name)' on $Org/$repo"
        }
    }
}

Write-Host "Label sync complete across $($Repos.Count) repository/repositories."
