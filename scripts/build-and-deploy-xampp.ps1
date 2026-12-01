<#
.SYNOPSIS
    Builds the Vue frontend and deploys the production bundle to XAMPP htdocs,
    with a backup of the previous build and a rollback switch.

.DESCRIPTION
    Produces frontend/dist with Vite's base path "/club-management/", then
    replaces only the generated artefacts (index.html, assets\ and .htaccess) in
    C:\xampp\htdocs\club-management\. Nothing else in that folder is touched, and
    the backend, .env files and SQLite databases are never read, copied or
    deleted.

    Before the previous build is replaced it is copied to BackupRoot (outside the
    deployed folder). If copying the new build fails, that backup is restored
    automatically. -Rollback restores the newest backup without building.

    Every path is validated first: the script refuses to deploy into the htdocs
    root, a drive root or the project folder, and refuses a BackupRoot inside
    the deployed folder.

.PARAMETER HtdocsPath
    XAMPP document root. Default: XamppHtdocsPath from deployment.config.ps1.

.PARAMETER AppFolderName
    Folder (and URL path) of the application. Default: AppFolderName from the
    settings file.

.PARAMETER BackupRoot
    Where backups are stored. Default: BackupRoot from the settings file.

.PARAMETER KeepBackups
    How many backups to keep. Default: KeepBackups from the settings file.

.PARAMETER SkipInstall
    Never run the install command; build with the dependencies already present.

.PARAMETER InstallApacheConfig
    Also copy deploy\apache\httpd-club-management.conf into
    C:\xampp\apache\conf\extra\ (the Include line in httpd.conf stays manual).

.PARAMETER Rollback
    Restore the newest backup into the deployed folder. No build is run.

.PARAMETER Yes
    Do not ask for confirmation (used by deploy-all.ps1 after its own prompt).

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\scripts\build-and-deploy-xampp.ps1

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\scripts\build-and-deploy-xampp.ps1 -Rollback
#>
[CmdletBinding()]
param(
    [string]$HtdocsPath = '',
    [string]$AppFolderName = '',
    [string]$BackupRoot = '',
    [int]$KeepBackups = 0,
    [switch]$SkipInstall,
    [switch]$InstallApacheConfig,
    [switch]$Rollback,
    [switch]$Yes,
    [string]$ConfigPath = ''
)

$ErrorActionPreference = 'Stop'

. (Join-Path (Join-Path $PSScriptRoot 'lib') 'deployment-common.ps1')

$settings = Get-DeploymentSettings -ConfigPath $ConfigPath
if ([string]::IsNullOrWhiteSpace($HtdocsPath)) { $HtdocsPath = $settings.XamppHtdocsPath }
if ([string]::IsNullOrWhiteSpace($AppFolderName)) { $AppFolderName = $settings.AppFolderName }
if ([string]::IsNullOrWhiteSpace($BackupRoot)) { $BackupRoot = $settings.BackupRoot }
if ($KeepBackups -le 0) { $KeepBackups = [int]$settings.KeepBackups }
# Never prune every backup: at least one must remain for -Rollback.
if ($KeepBackups -lt 1) { $KeepBackups = 1 }

$paths = Assert-SafeDeploymentTargets -Settings $settings -HtdocsPath $HtdocsPath `
    -AppFolderName $AppFolderName -BackupRoot $BackupRoot

$projectRoot = $settings.ProjectRoot
$frontendDir = Join-Path $projectRoot 'frontend'
$distDir = Join-Path $frontendDir 'dist'
$htaccessTemplate = Join-Path (Join-Path (Join-Path $projectRoot 'deploy') 'apache') '.htaccess'
$targetDir = $paths.Target
$backupRootPath = $paths.Backup
$basePath = "/$AppFolderName/"

Write-Host 'Club Management System - XAMPP build and deploy' -ForegroundColor White
Write-Host "Project root: $projectRoot"
Write-Host "Target:       $targetDir"
Write-Host "Backups:      $backupRootPath"

# --- Backups ----------------------------------------------------------------

function Get-Backups {
    param([string]$Root)
    if (-not (Test-Path -LiteralPath $Root)) { return @() }
    return @(Get-ChildItem -LiteralPath $Root -Directory -ErrorAction SilentlyContinue |
        Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName 'index.html') } |
        Sort-Object Name -Descending)
}

# Replaces the deployed artefacts with a backup. Only generated files are
# removed, so anything else living in the folder survives.
function Restore-Backup {
    param(
        [Parameter(Mandatory)][string]$BackupDir,
        [Parameter(Mandatory)][string]$TargetDir
    )
    foreach ($generated in @('assets', 'index.html')) {
        $generatedPath = Join-Path $TargetDir $generated
        if (Test-Path -LiteralPath $generatedPath) {
            Remove-Item -LiteralPath $generatedPath -Recurse -Force
        }
    }
    Copy-Item -Path (Join-Path $BackupDir '*') -Destination $TargetDir -Recurse -Force
    $manifest = Join-Path $TargetDir 'backup.json'
    if (Test-Path -LiteralPath $manifest) { Remove-Item -LiteralPath $manifest -Force }
    Write-Ok "Restored $BackupDir"
}

# --- Rollback mode ----------------------------------------------------------

if ($Rollback) {
    Write-Step 'Rolling back to the newest backup'
    $backups = Get-Backups -Root $backupRootPath
    if ($backups.Count -eq 0) {
        Stop-Deployment "No backup was found in $backupRootPath, so there is nothing to roll back to."
    }
    $latest = $backups[0]
    Write-Info "Backup:  $($latest.FullName)"
    Write-Info "Created: $($latest.LastWriteTime)"
    if (-not (Confirm-Action -Question "Replace the files in $targetDir with this backup?" -AssumeYes:$Yes)) {
        Write-Warn 'Rollback cancelled. Nothing was changed.'
        exit 0
    }
    try {
        Restore-Backup -BackupDir $latest.FullName -TargetDir $targetDir
    } catch {
        Stop-Deployment "Rollback failed: $($_.Exception.Message)"
    }
    Write-Host ''
    Write-Host 'Rollback finished.' -ForegroundColor Green
    Write-Host "  Frontend: http://localhost$basePath" -ForegroundColor White
    Write-Host '  Refresh the browser with Ctrl+F5 to load the restored assets.' -ForegroundColor White
    exit 0
}

# --- 1. Tooling -------------------------------------------------------------

Write-Step 'Checking Node.js and npm'
$node = Get-Command node -ErrorAction SilentlyContinue
$npm = Get-Command npm -ErrorAction SilentlyContinue
if (-not $node) {
    Stop-Deployment 'Node.js was not found on PATH. Install Node.js 20 LTS from https://nodejs.org, reopen the terminal and try again.'
}
if (-not $npm) {
    Stop-Deployment 'npm was not found on PATH. Reinstall Node.js (npm ships with it), reopen the terminal and try again.'
}
Write-Ok "node $(node --version)"
Write-Ok "npm  $(npm --version)"
if ($LASTEXITCODE -ne 0) { Stop-Deployment 'Node.js and npm are installed but do not run. Reinstall Node.js.' }

$packageJson = Join-Path $frontendDir 'package.json'
$lockFile = Join-Path $frontendDir 'package-lock.json'
if (-not (Test-Path -LiteralPath $packageJson)) { Stop-Deployment "frontend\package.json was not found in $projectRoot." }
if (-not (Test-Path -LiteralPath $lockFile)) {
    Stop-Deployment 'frontend\package-lock.json is missing. It is required: dependencies are installed from the lockfile.'
}

# --- 2. Dependencies (only when needed, always from the lockfile) -----------

Write-Step 'Checking frontend dependencies'
$nodeModules = Join-Path $frontendDir 'node_modules'
$needsInstall = -not (Test-Path -LiteralPath $nodeModules)
if (-not $needsInstall) {
    $needsInstall = (Get-Item -LiteralPath $lockFile).LastWriteTime -gt (Get-Item -LiteralPath $nodeModules).LastWriteTime
}

if ($SkipInstall) {
    if (-not (Test-Path -LiteralPath $nodeModules)) {
        Stop-Deployment 'node_modules does not exist, so -SkipInstall cannot work. Run the script without -SkipInstall first.'
    }
    Write-Ok 'Installation skipped (-SkipInstall).'
} elseif (-not $needsInstall) {
    Write-Ok 'node_modules already matches package-lock.json; no install needed.'
} else {
    $installExit = Invoke-CommandIn -Command $settings.InstallCommand -WorkingDirectory $frontendDir -Description 'Installing dependencies'
    if ($installExit -ne 0) {
        Stop-Deployment "Dependency installation failed (exit code $installExit). Nothing was deployed."
    }
    Write-Ok 'Dependencies installed from package-lock.json.'
}

# --- 3. Build ---------------------------------------------------------------

Write-Step "Building the frontend with base path $basePath"
$env:VITE_BASE_PATH = $basePath
Push-Location -LiteralPath $frontendDir
try {
    Write-Info "Running: $($settings.BuildCommand)"
    try {
        Invoke-Expression $settings.BuildCommand
        $buildExit = $LASTEXITCODE
    } catch {
        Write-Warn "The build command could not run: $($_.Exception.Message)"
        $buildExit = 1
    }
} finally {
    Pop-Location
    Remove-Item Env:\VITE_BASE_PATH -ErrorAction SilentlyContinue
}
if ($buildExit -ne 0) {
    Stop-Deployment "The frontend build failed (exit code $buildExit). Nothing was deployed; the previous version is still live."
}
Write-Ok 'Build finished.'

# --- 4. Check the build result before touching the deployment --------------

Write-Step 'Checking the build output'
$indexHtml = Join-Path $distDir 'index.html'
$assetsDir = Join-Path $distDir 'assets'
if (-not (Test-Path -LiteralPath $indexHtml)) { Stop-Deployment "Build output is incomplete: $indexHtml is missing." }
if (-not (Test-Path -LiteralPath $assetsDir)) { Stop-Deployment "Build output is incomplete: $assetsDir is missing." }
if ((Get-Item -LiteralPath $indexHtml).Length -eq 0) { Stop-Deployment "Build output is empty: $indexHtml has 0 bytes." }

$indexContent = Get-Content -LiteralPath $indexHtml -Raw
if ($indexContent -notmatch [regex]::Escape("$basePath" + 'assets/')) {
    Stop-Deployment "index.html does not reference $basePath assets. The build did not use the expected base path."
}
if (-not (Test-Path -LiteralPath $htaccessTemplate)) {
    Stop-Deployment "The SPA routing template is missing: $htaccessTemplate"
}
Write-Ok "Build output verified: $distDir"

# --- 5. Back up the current deployment -------------------------------------

Write-Step 'Backing up the currently deployed version'
$backupDir = $null
$hasExistingBuild = (Test-Path -LiteralPath (Join-Path $targetDir 'index.html')) -or `
    (Test-Path -LiteralPath (Join-Path $targetDir 'assets'))

if (-not $hasExistingBuild) {
    Write-Info 'No previous build is deployed yet; nothing to back up.'
} else {
    $stamp = Get-Date -Format 'yyyy-MM-dd_HH-mm-ss'
    $backupDir = Join-Path $backupRootPath $stamp
    New-Item -ItemType Directory -Path $backupDir -Force | Out-Null
    foreach ($item in @('assets', 'index.html', '.htaccess')) {
        $source = Join-Path $targetDir $item
        if (Test-Path -LiteralPath $source) {
            Copy-Item -LiteralPath $source -Destination $backupDir -Recurse -Force
        }
    }
    @{
        created  = (Get-Date).ToString('o')
        source   = $targetDir
        app      = $AppFolderName
        app_path = $basePath
    } | ConvertTo-Json | Set-Content -LiteralPath (Join-Path $backupDir 'backup.json') -Encoding UTF8
    Write-Ok "Previous build backed up to $backupDir"
}

# --- 6. Confirm and deploy -------------------------------------------------

if (-not (Confirm-Action -Question "Deploy the new build to $targetDir now?" -AssumeYes:$Yes)) {
    Write-Warn 'Deployment cancelled. The previous version was left untouched.'
    exit 0
}

Write-Step "Deploying to $targetDir"
if (-not (Test-Path -LiteralPath $targetDir)) {
    New-Item -ItemType Directory -Path $targetDir -Force | Out-Null
    Write-Ok "Created $targetDir"
}

try {
    # Remove only artefacts this script produces, so unrelated files survive.
    foreach ($generated in @('assets', 'index.html')) {
        $generatedPath = Join-Path $targetDir $generated
        if (Test-Path -LiteralPath $generatedPath) {
            Remove-Item -LiteralPath $generatedPath -Recurse -Force
        }
    }
    Copy-Item -Path (Join-Path $distDir '*') -Destination $targetDir -Recurse -Force
    Copy-Item -LiteralPath $htaccessTemplate -Destination (Join-Path $targetDir '.htaccess') -Force
} catch {
    Write-Warn "Copying the build failed: $($_.Exception.Message)"
    if ($backupDir) {
        try {
            Restore-Backup -BackupDir $backupDir -TargetDir $targetDir
            Stop-Deployment 'Deployment failed. The previous version was restored, so the site keeps working.'
        } catch {
            Stop-Deployment "Deployment failed and the automatic restore also failed. Restore manually from $backupDir"
        }
    }
    Stop-Deployment 'Deployment failed before any previous version existed. The site has no build right now; fix the error and run again.'
}
Write-Ok 'Copied index.html, assets\ and .htaccess'

# --- 7. Verify the deployed files ------------------------------------------

Write-Step 'Verifying the deployed files'
$deployedIndex = Join-Path $targetDir 'index.html'
if (-not (Test-Path -LiteralPath $deployedIndex)) { Stop-Deployment "Deployment verification failed: $deployedIndex is missing." }
$deployedContent = Get-Content -LiteralPath $deployedIndex -Raw
if ($deployedContent -notmatch [regex]::Escape("$basePath" + 'assets/')) {
    Stop-Deployment "Deployment verification failed: $deployedIndex does not reference $basePath assets."
}
Write-Ok 'Deployed index.html references the expected assets.'

# --- 8. Keep only the newest backups --------------------------------------

if (Test-Path -LiteralPath $backupRootPath) {
    $allBackups = @(Get-ChildItem -LiteralPath $backupRootPath -Directory -ErrorAction SilentlyContinue |
        Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName 'index.html') } |
        Sort-Object Name -Descending)
    if ($allBackups.Count -gt $KeepBackups) {
        $allBackups | Select-Object -Skip $KeepBackups | ForEach-Object {
            try {
                Remove-Item -LiteralPath $_.FullName -Recurse -Force
                Write-Info "Removed old backup $($_.Name)"
            } catch {
                Write-Warn "Could not remove old backup $($_.Name)"
            }
        }
    }
}

# --- 9. Optional: install the Apache fragment ------------------------------

if ($InstallApacheConfig) {
    Write-Step 'Installing the Apache configuration fragment'
    $extraConfDir = Join-Path (Split-Path -Parent (Split-Path -Parent $HtdocsPath)) 'apache\conf\extra'
    if (-not (Test-Path -LiteralPath $extraConfDir)) { $extraConfDir = 'C:\xampp\apache\conf\extra' }
    if (-not (Test-Path -LiteralPath $extraConfDir)) {
        Stop-Deployment "The XAMPP Apache configuration folder was not found (looked in $extraConfDir)."
    }
    Copy-Item -LiteralPath (Join-Path (Join-Path $projectRoot 'deploy') 'apache\httpd-club-management.conf') `
        -Destination (Join-Path $extraConfDir 'httpd-club-management.conf') -Force
    Write-Ok "Copied httpd-club-management.conf to $extraConfDir"
    Write-Warn 'Manual step left: httpd.conf must contain "Include conf/extra/httpd-club-management.conf", then restart Apache.'
}

# --- 10. Summary -----------------------------------------------------------

Write-Host ''
Write-Host 'Deployment finished.' -ForegroundColor Green
Write-Host "  Frontend: http://localhost$basePath" -ForegroundColor White
Write-Host "  API:      http://localhost/api/v1  (proxied to http://$($settings.BackendHost):$($settings.BackendPort))" -ForegroundColor White
Write-Host '  Backend:  start it with  powershell -ExecutionPolicy Bypass -File .\scripts\start-backend.ps1' -ForegroundColor White
Write-Host '  Rollback: powershell -ExecutionPolicy Bypass -File .\scripts\build-and-deploy-xampp.ps1 -Rollback' -ForegroundColor White
exit 0
