<#
.SYNOPSIS
    Runs the whole workflow: validate, deploy to XAMPP, show the Git changes,
    then ask before committing and pushing.

.DESCRIPTION
    Each step is separate and the script stops at the first failure:

      1. validate the project (type check, frontend tests, backend tests),
      2. build and deploy the frontend to XAMPP (with a backup of the previous
         build, so the live site can be rolled back),
      3. show the Git changes,
      4. ask for confirmation and publish through publish-github.ps1
         (which pushes without force).

    The backend is a separate process and is never started by this script.

.PARAMETER Message
    Commit message for the publishing step. Empty means "ask me".

.PARAMETER Yes
    Do not ask for the deployment and publishing confirmations.

.PARAMETER SkipValidation
    Skip step 1 (the deploy script still builds the project).

.PARAMETER SkipGitHub
    Deploy locally only; do not show or publish Git changes.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\scripts\deploy-all.ps1

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\scripts\deploy-all.ps1 -SkipGitHub
#>
[CmdletBinding()]
param(
    [string]$Message = '',
    [string]$ConfigPath = '',
    [switch]$Yes,
    [switch]$SkipValidation,
    [switch]$SkipGitHub
)

$ErrorActionPreference = 'Stop'

. (Join-Path (Join-Path $PSScriptRoot 'lib') 'deployment-common.ps1')

$settings = Get-DeploymentSettings -ConfigPath $ConfigPath
$projectRoot = $settings.ProjectRoot

Write-Host '==============================================================' -ForegroundColor White
Write-Host ' Club Management System - full deployment' -ForegroundColor White
Write-Host '==============================================================' -ForegroundColor White
Write-Host "Project: $projectRoot"
Write-Host "XAMPP:   $($settings.XamppHtdocsPath)\$($settings.AppFolderName)"
Write-Host "GitHub:  $($settings.GitHubRemote)/$($settings.GitHubBranch)"

# --- Step 1: validate -------------------------------------------------------

Write-Host ''
Write-Host '--- Step 1/4: validate the project ---' -ForegroundColor Cyan
if ($SkipValidation) {
    Write-Warn 'Validation skipped (-SkipValidation).'
} else {
    Invoke-ProjectValidation -Settings $settings
    Write-Ok 'Validation finished.'
}

# --- Step 2: build and deploy ----------------------------------------------

Write-Host ''
Write-Host '--- Step 2/4: build and deploy to XAMPP ---' -ForegroundColor Cyan
if (-not (Confirm-Action -Question 'Build the frontend and deploy it to the local XAMPP folder now?' -AssumeYes:$Yes)) {
    Write-Warn 'Deployment cancelled. Nothing was built, deployed, committed or pushed.'
    exit 0
}

& (Join-Path $PSScriptRoot 'build-and-deploy-xampp.ps1') -Yes -ConfigPath $ConfigPath
if ($LASTEXITCODE -ne 0) {
    Stop-Deployment 'The XAMPP deployment failed. The workflow stops here; nothing was committed or pushed.'
}
Write-Ok 'Deployed to XAMPP.'

if ($SkipGitHub) {
    Write-Host ''
    Write-Host 'Done. GitHub publishing was skipped (-SkipGitHub).' -ForegroundColor Green
    exit 0
}

# --- Step 3: show the Git changes ------------------------------------------

Write-Host ''
Write-Host '--- Step 3/4: Git changes ---' -ForegroundColor Cyan
if (-not (Get-Command git -ErrorAction SilentlyContinue)) {
    Stop-Deployment 'Git was not found on PATH, so the Git steps cannot run. Install Git from https://git-scm.com and reopen the terminal. The XAMPP deployment above is already finished.'
}
Push-Location -LiteralPath $projectRoot
try {
    & git status --short
    $statusExit = $LASTEXITCODE
    Write-Host ''
    & git diff --stat
    & git diff --cached --stat
} finally {
    Pop-Location
}
if ($statusExit -ne 0) {
    Stop-Deployment 'git status failed. The workflow stops here; nothing was committed or pushed.'
}

# --- Step 4: publish -------------------------------------------------------

Write-Host ''
Write-Host '--- Step 4/4: publish to GitHub ---' -ForegroundColor Cyan
Push-Location -LiteralPath $projectRoot
try {
    $pending = @(& git status --porcelain)
    if ($pending.Count -eq 0) {
        Write-Ok 'There is nothing to publish: the working tree has no changes.'
        exit 0
    }
} finally {
    Pop-Location
}

Write-Info "Files with changes: $($pending.Count)"
if (-not (Confirm-Action -Question "Commit these changes and push them to $($settings.GitHubRemote)/$($settings.GitHubBranch)?" -AssumeYes:$Yes)) {
    Write-Warn 'Publishing cancelled. The local deployment is finished; nothing was committed or pushed.'
    exit 0
}

& (Join-Path $PSScriptRoot 'publish-github.ps1') -Message $Message -Yes -SkipValidation -ConfigPath $ConfigPath
if ($LASTEXITCODE -ne 0) {
    Stop-Deployment 'Publishing failed. The local deployment is still in place; fix the error and publish again.'
}

Write-Host ''
Write-Host 'All steps finished successfully.' -ForegroundColor Green
Write-Host "  Site: http://localhost/$($settings.AppFolderName)/" -ForegroundColor White
exit 0
