[CmdletBinding()]
param(
    [string]$Org = "cael-apps",
    [Parameter(Mandatory = $true)]
    [string]$Repo,
    [Parameter(Mandatory = $true)]
    [string]$Description,
    [string]$Topics = "",
    [string]$RequiredChecks = "ci / check-and-test,ci / check-and-test-linux,ci / security-audit",
    [switch]$CreateRepo,
    [switch]$SkipCodeQL,
    [switch]$SkipRequiredChecks
)

$ErrorActionPreference = "Stop"

$topicList = @($Topics -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ })
$checkList = if ($SkipRequiredChecks) {
    @()
} else {
    @($RequiredChecks -split ',' | ForEach-Object { $_.Trim() } | Where-Object { $_ })
}

$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$tempFiles = [System.Collections.Generic.List[string]]::new()

function Write-JsonTemp {
    param([object]$Data, [string]$Label)
    $path = Join-Path $env:TEMP ("cael-bootstrap-" + $Label + "-" + [guid]::NewGuid().ToString("N") + ".json")
    $json = $Data | ConvertTo-Json -Depth 10
    [System.IO.File]::WriteAllText($path, $json, $utf8NoBom)
    $tempFiles.Add($path)
    return $path
}

function Upsert-Ruleset {
    param(
        [string]$OrgName,
        [string]$RepoName,
        [object]$Payload,
        [System.Collections.IEnumerable]$Existing
    )
    $name = $Payload.name
    $match = $null
    foreach ($item in $Existing) {
        if ($null -ne $item -and $item.name -eq $name) {
            $match = $item
            break
        }
    }
    $file = Write-JsonTemp -Data $Payload -Label ($name -replace '[^a-zA-Z0-9]+', '-')
    if ($null -ne $match) {
        $matchId = "$($match.id)".Trim()
        if ($matchId -notmatch '^\d+$') {
            throw "Invalid ruleset id '$matchId' for ruleset '$name' on $OrgName/$RepoName"
        }
        Write-Host "Updating ruleset '$name' (id=$matchId)..."
        gh api -X PUT "repos/$OrgName/$RepoName/rulesets/$matchId" --input $file | Out-Null
    } else {
        Write-Host "Creating ruleset '$name'..."
        gh api -X POST "repos/$OrgName/$RepoName/rulesets" --input $file | Out-Null
    }
    if ($LASTEXITCODE -ne 0) {
        throw "Failed to apply ruleset '$name' on $OrgName/$RepoName"
    }
}

try {
    if ($CreateRepo) {
        Write-Host "Creating public repository $Org/$Repo..."
        gh repo create "$Org/$Repo" --public --description $Description
        if ($LASTEXITCODE -ne 0) {
            throw "Failed to create repository $Org/$Repo"
        }
    }

    Write-Host "Applying repository metadata, merge rules, and security settings to $Org/$Repo..."
    $repoPatch = @{
        description = $Description
        has_issues = $true
        has_wiki = $false
        has_projects = $false
        has_discussions = $false
        allow_squash_merge = $true
        allow_merge_commit = $false
        allow_rebase_merge = $false
        delete_branch_on_merge = $true
        allow_auto_merge = $false
        security_and_analysis = @{
            secret_scanning = @{ status = "enabled" }
            secret_scanning_push_protection = @{ status = "enabled" }
            dependabot_security_updates = @{ status = "enabled" }
        }
    }
    $repoPatchFile = Write-JsonTemp -Data $repoPatch -Label "repo-patch"
    gh api -X PATCH "repos/$Org/$Repo" --input $repoPatchFile | Out-Null
    if ($LASTEXITCODE -ne 0) {
        throw "Failed to update repository settings for $Org/$Repo"
    }

    Write-Host "Enabling Sponsorships feature (so org .github/FUNDING.yml renders)..."
    $repoNodeId = (gh api "repos/$Org/$Repo" --jq .node_id).Trim()
    if ($LASTEXITCODE -ne 0 -or -not $repoNodeId) {
        throw "Failed to look up node_id for $Org/$Repo"
    }
    gh api graphql -F id=$repoNodeId -f query='mutation($id:ID!){updateRepository(input:{repositoryId:$id,hasSponsorshipsEnabled:true}){repository{name hasSponsorshipsEnabled}}}' | Out-Null
    if ($LASTEXITCODE -ne 0) {
        throw "Failed to enable Sponsorships feature for $Org/$Repo"
    }

    Write-Host "Enabling vulnerability alerts..."
    gh api -X PUT "repos/$Org/$Repo/vulnerability-alerts" | Out-Null
    if ($LASTEXITCODE -ne 0) {
        throw "Failed to enable vulnerability alerts for $Org/$Repo"
    }

    Write-Host "Setting GitHub Actions default workflow permissions to read-only..."
    $wfPerms = @{
        default_workflow_permissions = "read"
        can_approve_pull_request_reviews = $false
    }
    $wfPermsFile = Write-JsonTemp -Data $wfPerms -Label "wf-perms"
    gh api -X PUT "repos/$Org/$Repo/actions/permissions/workflow" --input $wfPermsFile | Out-Null
    if ($LASTEXITCODE -ne 0) {
        throw "Failed to set Actions workflow permissions for $Org/$Repo"
    }

    if ($topicList.Count -gt 0) {
        Write-Host "Setting topics: $($topicList -join ', ')..."
        $topicsFile = Write-JsonTemp -Data @{ names = $topicList } -Label "topics"
        gh api -X PUT "repos/$Org/$Repo/topics" --input $topicsFile | Out-Null
        if ($LASTEXITCODE -ne 0) {
            throw "Failed to set topics for $Org/$Repo"
        }
    }

    if (-not $SkipCodeQL) {
        Write-Host "Configuring CodeQL default setup..."
        $codeqlFile = Write-JsonTemp -Data @{ state = "configured"; query_suite = "default" } -Label "codeql"
        gh api -X PATCH "repos/$Org/$Repo/code-scanning/default-setup" --input $codeqlFile | Out-Null
        if ($LASTEXITCODE -ne 0) {
            throw "Failed to configure CodeQL default setup for $Org/$Repo"
        }
    }

    Write-Host "Reading existing rulesets..."
    $existingRaw = gh api "repos/$Org/$Repo/rulesets"
    if ($LASTEXITCODE -ne 0) {
        throw "Failed to read existing rulesets for $Org/$Repo"
    }
    $existingJson = ($existingRaw -join "`n").Trim()
    $existing = [System.Collections.Generic.List[object]]::new()
    if ($existingJson) {
        $parsed = ConvertFrom-Json -InputObject $existingJson
        if ($parsed -is [System.Array]) {
            foreach ($item in $parsed) {
                $existing.Add($item)
            }
        } elseif ($null -ne $parsed) {
            $existing.Add($parsed)
        }
    }

    $mainRules = [System.Collections.Generic.List[object]]::new()
    $mainRules.Add(@{ type = "deletion" })
    $mainRules.Add(@{ type = "non_fast_forward" })
    $mainRules.Add(@{ type = "required_linear_history" })
    if ($checkList.Count -gt 0) {
        $checks = @($checkList | ForEach-Object { @{ context = $_ } })
        $mainRules.Add(@{
            type = "required_status_checks"
            parameters = @{
                strict_required_status_checks_policy = $false
                do_not_enforce_on_create = $false
                required_status_checks = $checks
            }
        })
    }

    $rulesetMain = @{
        name = "Protect main"
        target = "branch"
        enforcement = "active"
        conditions = @{
            ref_name = @{
                exclude = @()
                include = @("~DEFAULT_BRANCH")
            }
        }
        rules = $mainRules.ToArray()
        bypass_actors = @(
            @{
                actor_id = 5
                actor_type = "RepositoryRole"
                bypass_mode = "always"
            }
        )
    }
    Upsert-Ruleset -OrgName $Org -RepoName $Repo -Payload $rulesetMain -Existing $existing

    $rulesetTags = @{
        name = "Protect release tags"
        target = "tag"
        enforcement = "active"
        conditions = @{
            ref_name = @{
                exclude = @()
                include = @("refs/tags/v*")
            }
        }
        rules = @(
            @{ type = "deletion" },
            @{ type = "update" },
            @{ type = "non_fast_forward" }
        )
        bypass_actors = @(
            @{
                actor_id = 5
                actor_type = "RepositoryRole"
                bypass_mode = "always"
            }
        )
    }
    Upsert-Ruleset -OrgName $Org -RepoName $Repo -Payload $rulesetTags -Existing $existing

    Write-Host "Syncing standard issue template labels..."
    $templateLabels = @(
        @{ Name = "localization"; Color = "0075ca"; Description = "Translation fix, RTL/plural issue, or locale request" },
        @{ Name = "theme"; Color = "5319e7"; Description = "Color theme request or contrast improvement" },
        @{ Name = "font"; Color = "0e8a16"; Description = "Bundled or fallback font request" },
        @{ Name = "needs-template"; Color = "d93f0b"; Description = "Issue needs required template fields before triage" }
    )
    foreach ($label in $templateLabels) {
        gh label create $label.Name `
            --repo "$Org/$Repo" `
            --color $label.Color `
            --description $label.Description `
            --force | Out-Null
        if ($LASTEXITCODE -ne 0) {
            throw "Failed to upsert label '$($label.Name)' on $Org/$Repo"
        }
    }

    Write-Host "Bootstrap complete for $Org/$Repo."
    Write-Host "Reminder: Start desktop GUI apps from cael-apps/cael-app-template (which includes @v1 workflow stubs), and do NOT create a local .github/ISSUE_TEMPLATE/ directory or .github/FUNDING.yml (so org templates and funding links are inherited)."
}
finally {
    foreach ($f in $tempFiles) {
        if (Test-Path $f) {
            Remove-Item -Force $f -ErrorAction SilentlyContinue
        }
    }
}
