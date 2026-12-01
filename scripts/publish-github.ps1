<#
.SYNOPSIS
    Validates the project, shows the pending Git changes and, after your
    explicit confirmation, commits and pushes them.

.DESCRIPTION
    The script never pushes on its own. It performs these steps in order and
    stops at the first failure:

      1. checks that Git is installed and that the project is a repository,
      2. checks the checked-out branch and that the remote exists,
      3. checks the remote branch (fetching it when it exists) and refuses to
         continue when the remote has commits you do not have (so nothing is
         ever overwritten),
      4. refuses to commit .env files, database files, virtual environments,
         node_modules, build output or key files,
      5. runs frontend type checking, frontend tests, the production build and
         the backend tests,
      6. shows the staged diff and asks for confirmation,
      7. commits with your message and pushes without force.

    -DryRun stops after showing what would be committed, so you can inspect
    everything without making a commit.

.PARAMETER Message
    Commit message. When empty you are asked for one.

.PARAMETER Branch
    Branch to push to. Default: GitHubBranch from deployment.config.ps1.

.PARAMETER Remote
    Remote name. Default: GitHubRemote from deployment.config.ps1.

.PARAMETER Yes
    Skip the confirmation prompt. Used by deploy-all.ps1 after its own prompt.

.PARAMETER DryRun
    Validate, stage and show the diff, then stop without committing or pushing.

.PARAMETER SkipValidation
    Do not run type checking, tests and the build again (used by deploy-all.ps1,
    which already validated the project).

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\scripts\publish-github.ps1

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\scripts\publish-github.ps1 -DryRun
#>
[CmdletBinding()]
param(
    [string]$Message = '',
    [string]$Remote = '',
    [string]$Branch = '',
    [string]$ConfigPath = '',
    [switch]$Yes,
    [switch]$DryRun,
    [switch]$SkipValidation
)

$ErrorActionPreference = 'Stop'

. (Join-Path (Join-Path $PSScriptRoot 'lib') 'deployment-common.ps1')

$settings = Get-DeploymentSettings -ConfigPath $ConfigPath
if ([string]::IsNullOrWhiteSpace($Remote)) { $Remote = $settings.GitHubRemote }
if ([string]::IsNullOrWhiteSpace($Branch)) { $Branch = $settings.GitHubBranch }
$projectRoot = $settings.ProjectRoot

Write-Host 'Club Management System - GitHub publish' -ForegroundColor White
Write-Host "Project root: $projectRoot"
Write-Host "Remote:       $Remote"
Write-Host "Branch:       $Branch"

# --- 1. Git and repository -------------------------------------------------

Write-Step 'Checking Git and the repository'
if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    Stop-Deployment 'Git was not found on PATH. Install Git from https://git-scm.com and reopen the terminal.'
}

Push-Location -LiteralPath $projectRoot
try {
    & git rev-parse --is-inside-work-tree *> $null
    if ($LASTEXITCODE -ne 0) {
        Stop-Deployment "$projectRoot is not a Git repository. Run the script from inside the project."
    }
    Write-Ok 'Git repository found.'

    $currentBranch = (& git rev-parse --abbrev-ref HEAD) -join ''
    if ($LASTEXITCODE -ne 0) { Stop-Deployment 'Could not read the current Git branch.' }
    if ($currentBranch -eq 'HEAD') { Stop-Deployment 'The repository is in detached HEAD state. Check out a branch (git switch main) and try again.' }
    if ($currentBranch -ne $Branch) {
        Stop-Deployment "You are on branch '$currentBranch' but the settings say '$Branch'. Switch first with: git switch $Branch"
    }
    Write-Ok "Branch: $currentBranch"

    $remotes = @(& git remote)
    if ($remotes -notcontains $Remote) {
        Stop-Deployment "Remote '$Remote' does not exist. Existing remotes: $($remotes -join ', ')"
    }

    # --- 2. Check the remote before anything is overwritten -----------------
    Write-Step "Checking $Remote/$Branch for new commits"
    $remoteRefLines = @(& git ls-remote --heads $Remote "refs/heads/$Branch" 2>&1)
    if ($LASTEXITCODE -ne 0) {
        Stop-Deployment "Could not reach $Remote. Check your network connection and your GitHub access, then try again."
    }
    $remoteRefLines = @($remoteRefLines | Where-Object { $_ -match '^[0-9a-f]{40}\s' })

    if ($remoteRefLines.Count -eq 0) {
        Write-Info "Branch '$Branch' does not exist on $Remote yet; this push will create it."
    } else {
        & git fetch $Remote $Branch *> $null
        if ($LASTEXITCODE -ne 0) {
            Stop-Deployment "Fetching $Remote/$Branch failed. Nothing was committed or pushed. Check your network connection and try again."
        }
        $behind = (& git rev-list --count "HEAD..FETCH_HEAD") -join ''
        if ($LASTEXITCODE -eq 0 -and [int]$behind -gt 0) {
            Stop-Deployment "$Remote/$Branch has $behind commit(s) that you do not have. Nothing was committed or pushed. Run 'git pull --ff-only $Remote $Branch', resolve any conflicts, and try again."
        }
        Write-Ok 'The remote has no commits that you are missing.'
    }

    # --- 3. Which files changed? -------------------------------------------
    Write-Step 'Reading the working tree status'
    $statusLines = @(& git status --porcelain)
    if ($LASTEXITCODE -ne 0) { Stop-Deployment 'git status failed.' }

    $changed = @()
    foreach ($line in $statusLines) {
        if ([string]::IsNullOrWhiteSpace($line)) { continue }
        $path = $line.Substring(3).Trim()
        if ($path -match '^"?(.+?)"? -> "?(.+?)"?$') { $path = $Matches[2] }
        $path = $path.Trim('"')
        if ($path) { $changed += $path }
    }

    if ($changed.Count -eq 0) {
        Write-Ok 'There is nothing to publish: the working tree has no changes.'
        exit 0
    }

    # --- 4. Refuse secrets, databases and generated folders ---------------
    Write-Step 'Checking the changed files for secrets and generated content'
    $blockedPatterns = @(
        '\.env$',
        '\.env\.(?!example$)',
        '\.(db|sqlite|sqlite3)$',
        '(^|/)node_modules/',
        '(^|/)\.venv/',
        '(^|/)__pycache__/',
        '(^|/)dist/',
        '(^|/)\.git/',
        '\.(pem|key|pfx|p12)$'
    )
    $blocked = @()
    foreach ($path in $changed) {
        $normalized = $path.Replace('\', '/')
        foreach ($pattern in $blockedPatterns) {
            if ($normalized -match $pattern) { $blocked += $path; break }
        }
    }
    if ($blocked.Count -gt 0) {
        $blocked | ForEach-Object { Write-Warn "Blocked: $_" }
        Stop-Deployment 'The list above must not be committed. Add it to .gitignore (or delete it), then run the script again. Nothing was committed or pushed.'
    }
    Write-Ok "$($changed.Count) changed file(s), none of them secret or generated."

    # --- 5. Validate -------------------------------------------------------
    if ($SkipValidation) {
        Write-Warn 'Validation was skipped (-SkipValidation).'
    } else {
        Invoke-ProjectValidation -Settings $settings -IncludeFrontendBuild
    }

    # --- 6. Stage and show the proposed commit ----------------------------
    Write-Step 'Staging the changes'
    foreach ($path in $changed) {
        & git add -- $path
        if ($LASTEXITCODE -ne 0) { Stop-Deployment "Could not stage: $path" }
    }

    & git diff --cached --check
    if ($LASTEXITCODE -ne 0) {
        Write-Warn 'git diff --check reported whitespace problems (see above).'
    }

    Write-Step 'Proposed commit'
    & git diff --cached --stat
    Write-Host ''
    & git diff --cached --name-status
    Write-Host ''
    $diffLines = @(& git diff --cached)
    $maxLines = 200
    if ($diffLines.Count -gt $maxLines) {
        $diffLines | Select-Object -First $maxLines
        Write-Warn "The diff has $($diffLines.Count) lines; only the first $maxLines are shown above."
    } else {
        $diffLines
    }

    if ([string]::IsNullOrWhiteSpace($Message)) {
        $Message = Read-Host "`nCommit message"
    }
    if ([string]::IsNullOrWhiteSpace($Message)) {
        & git reset --quiet -- $changed
        Stop-Deployment 'A commit message is required. Nothing was committed or pushed.'
    }

    if ($DryRun) {
        Write-Host ''
        Write-Host 'Dry run: nothing was committed or pushed.' -ForegroundColor Yellow
        Write-Host "  Would commit: $Message" -ForegroundColor White
        Write-Host "  Would push:   $Remote $Branch" -ForegroundColor White
        & git reset --quiet -- $changed
        exit 0
    }

    if (-not (Confirm-Action -Question "Commit these changes and push to $Remote/$Branch?" -AssumeYes:$Yes)) {
        & git reset --quiet -- $changed
        Write-Warn 'Cancelled. Changes were left in the working tree; nothing was committed or pushed.'
        exit 0
    }

    # --- 7. Commit and push ------------------------------------------------
    Write-Step 'Committing'
    $identityName = (& git config user.name) -join ''
    $identityEmail = (& git config user.email) -join ''
    if ([string]::IsNullOrWhiteSpace($identityName) -or [string]::IsNullOrWhiteSpace($identityEmail)) {
        Stop-Deployment 'Git has no user.name / user.email configured. Set them once: git config --global user.name "Your Name" ; git config --global user.email "you@example.com"'
    }

    $Message | & git commit -F -
    if ($LASTEXITCODE -ne 0) {
        Stop-Deployment 'The commit failed (see the message above). Nothing was pushed.'
    }
    $commitHash = (& git rev-parse HEAD) -join ''
    Write-Ok "Commit created: $commitHash"

    Write-Step 'Pushing (never with force)'
    & git push $Remote "HEAD:$Branch"
    if ($LASTEXITCODE -ne 0) {
        Stop-Deployment 'The push was rejected. Nothing was overwritten. Run the script again, or pull with "git pull --ff-only" first.'
    }

    Write-Step 'Verifying the remote'
    & git fetch $Remote $Branch *> $null
    $remoteLine = @(& git ls-remote $Remote "refs/heads/$Branch")
    $remoteHash = if ($remoteLine.Count -gt 0) { ($remoteLine[0] -split '\s+')[0] } else { '' }
    if ($remoteHash -eq $commitHash) {
        Write-Ok "$Remote/$Branch now points to $commitHash"
    } else {
        Write-Warn "Could not confirm the remote hash (remote: $remoteHash). Check https://github.com manually."
    }
} finally {
    Pop-Location
}

Write-Host ''
Write-Host 'Publishing finished.' -ForegroundColor Green
exit 0
