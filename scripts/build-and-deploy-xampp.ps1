<#
.SYNOPSIS
    Builds the Vue frontend and deploys the production bundle to XAMPP htdocs.

.DESCRIPTION
    Produces frontend/dist with Vite's base path "/club-management/" (so the app
    lives at http://localhost/club-management/), then copies the result into
    C:\xampp\htdocs\club-management\ together with the SPA .htaccess file.

    Only generated artefacts (assets\ and index.html) are removed before
    copying. Unrelated files, the backend and every SQLite database are left
    untouched. Nothing is deployed when the build fails.

.PARAMETER HtdocsPath
    XAMPP document root. Default: C:\xampp\htdocs

.PARAMETER AppFolderName
    Folder (and therefore URL path) of the application. Default: club-management

.PARAMETER SkipInstall
    Never run "npm ci"; build with the dependencies that are already installed.

.PARAMETER InstallApacheConfig
    Also copy deploy\apache\httpd-club-management.conf into
    C:\xampp\apache\conf\extra\ (the Include line in httpd.conf stays manual).

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\scripts\build-and-deploy-xampp.ps1

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\scripts\build-and-deploy-xampp.ps1 -InstallApacheConfig
#>
[CmdletBinding()]
param(
    [string]$HtdocsPath = 'C:\xampp\htdocs',
    [string]$AppFolderName = 'club-management',
    [switch]$SkipInstall,
    [switch]$InstallApacheConfig
)

$ErrorActionPreference = 'Stop'

function Write-Step([string]$Message) { Write-Host "`n==> $Message" -ForegroundColor Cyan }
function Write-Ok([string]$Message) { Write-Host "    [OK] $Message" -ForegroundColor Green }
function Write-Warn([string]$Message) { Write-Host "    [!] $Message" -ForegroundColor Yellow }
function Fail([string]$Message) {
    Write-Host "`n[ERROR] $Message" -ForegroundColor Red
    exit 1
}

if ([string]::IsNullOrWhiteSpace($AppFolderName)) { Fail 'AppFolderName must not be empty.' }

$projectRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$frontendDir = Join-Path $projectRoot 'frontend'
$distDir = Join-Path $frontendDir 'dist'
$htaccessTemplate = Join-Path $projectRoot 'deploy\apache\.htaccess'
$targetDir = Join-Path $HtdocsPath $AppFolderName
$basePath = "/$AppFolderName/"

Write-Host 'Club Management System — XAMPP build and deploy' -ForegroundColor White
Write-Host "Project root: $projectRoot"

# --- 1. Tooling -------------------------------------------------------------
Write-Step 'Checking Node.js and npm'
$node = Get-Command node -ErrorAction SilentlyContinue
$npm = Get-Command npm -ErrorAction SilentlyContinue
if (-not $node) {
    Fail 'Node.js was not found on PATH. Install Node.js 20 LTS from https://nodejs.org, reopen the terminal and try again.'
}
if (-not $npm) {
    Fail 'npm was not found on PATH. Reinstall Node.js (npm ships with it), reopen the terminal and try again.'
}
Write-Ok "node $(node --version)"
Write-Ok "npm  $(npm --version)"
if ($LASTEXITCODE -ne 0) { Fail 'Node.js and npm are installed but do not run. Reinstall Node.js.' }

if (-not (Test-Path -LiteralPath (Join-Path $frontendDir 'package.json'))) {
    Fail "frontend\package.json was not found in $projectRoot."
}
$lockFile = Join-Path $frontendDir 'package-lock.json'
if (-not (Test-Path -LiteralPath $lockFile)) {
    Fail "frontend\package-lock.json is missing. It is required: this script installs with 'npm ci'."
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
        Fail 'node_modules does not exist, so -SkipInstall cannot work. Run the script without -SkipInstall first.'
    }
    Write-Ok 'Installation skipped (-SkipInstall).'
} elseif (-not $needsInstall) {
    Write-Ok 'node_modules already matches package-lock.json; no install needed.'
} else {
    Push-Location $frontendDir
    try {
        Write-Host '    Running: npm ci --no-audit --no-fund'
        & npm ci --no-audit --no-fund
        $installExit = $LASTEXITCODE
    } finally {
        Pop-Location
    }
    if ($installExit -ne 0) {
        Fail "npm ci failed (exit code $installExit). Nothing was deployed. Fix the error above and run the script again."
    }
    Write-Ok 'Dependencies installed from package-lock.json.'
}

# --- 3. Build ---------------------------------------------------------------
Write-Step "Building the frontend with base path $basePath"
$env:VITE_BASE_PATH = $basePath
Push-Location $frontendDir
try {
    Write-Host '    Running: npm run build'
    & npm run build
    $buildExit = $LASTEXITCODE
} finally {
    Pop-Location
    Remove-Item Env:\VITE_BASE_PATH -ErrorAction SilentlyContinue
}
if ($buildExit -ne 0) {
    Fail "The frontend build failed (exit code $buildExit). Nothing was deployed; read the errors above."
}
Write-Ok 'Build finished.'

# --- 4. Check the build result ---------------------------------------------
Write-Step 'Checking the build output'
$indexHtml = Join-Path $distDir 'index.html'
$assetsDir = Join-Path $distDir 'assets'
if (-not (Test-Path -LiteralPath $indexHtml)) { Fail "Build output is incomplete: $indexHtml is missing." }
if (-not (Test-Path -LiteralPath $assetsDir)) { Fail "Build output is incomplete: $assetsDir is missing." }
if ((Get-Item -LiteralPath $indexHtml).Length -eq 0) { Fail "Build output is empty: $indexHtml has 0 bytes." }

$indexContent = Get-Content -LiteralPath $indexHtml -Raw
if ($indexContent -notmatch [regex]::Escape("$basePath" + 'assets/')) {
    Fail "index.html does not reference $basePath assets. The build did not use the expected base path."
}
Write-Ok "Build output verified: $distDir"

# --- 5. Check the deployment target ----------------------------------------
Write-Step 'Checking the XAMPP htdocs folder'
if (-not (Test-Path -LiteralPath $HtdocsPath)) {
    Fail "XAMPP htdocs was not found at $HtdocsPath. Install XAMPP (https://www.apachefriends.org), or pass -HtdocsPath `"D:\xampp\htdocs`"."
}
$resolvedHtdocs = (Resolve-Path -LiteralPath $HtdocsPath).Path.TrimEnd('\')
if ($targetDir.TrimEnd('\') -eq $resolvedHtdocs) {
    Fail 'Refusing to deploy into the htdocs root itself. Pass a different -AppFolderName.'
}
if (-not (Test-Path -LiteralPath $htaccessTemplate)) {
    Fail "The SPA routing template is missing: $htaccessTemplate"
}

# --- 6. Deploy -------------------------------------------------------------
Write-Step "Deploying to $targetDir"
if (-not (Test-Path -LiteralPath $targetDir)) {
    New-Item -ItemType Directory -Path $targetDir -Force | Out-Null
    Write-Ok "Created $targetDir"
}

# Remove only artefacts this script produced, so anything else in the folder
# (and, above all, no database file) is preserved.
foreach ($generated in @('assets', 'index.html')) {
    $generatedPath = Join-Path $targetDir $generated
    if (Test-Path -LiteralPath $generatedPath) {
        Remove-Item -LiteralPath $generatedPath -Recurse -Force
    }
}

Copy-Item -Path (Join-Path $distDir '*') -Destination $targetDir -Recurse -Force
Copy-Item -LiteralPath $htaccessTemplate -Destination (Join-Path $targetDir '.htaccess') -Force
Write-Ok 'Copied index.html, assets\ and .htaccess'

# --- 7. Optional: install the Apache fragment ------------------------------
if ($InstallApacheConfig) {
    Write-Step 'Installing the Apache configuration fragment'
    $extraConfDir = Join-Path (Split-Path -Parent (Split-Path -Parent $HtdocsPath)) 'apache\conf\extra'
    if (-not (Test-Path -LiteralPath $extraConfDir)) { $extraConfDir = 'C:\xampp\apache\conf\extra' }
    if (-not (Test-Path -LiteralPath $extraConfDir)) {
        Fail "The XAMPP Apache configuration folder was not found (looked in $extraConfDir)."
    }
    Copy-Item -LiteralPath (Join-Path $projectRoot 'deploy\apache\httpd-club-management.conf') `
        -Destination (Join-Path $extraConfDir 'httpd-club-management.conf') -Force
    Write-Ok "Copied httpd-club-management.conf to $extraConfDir"
    Write-Warn 'Manual step left: httpd.conf must contain "Include conf/extra/httpd-club-management.conf", then restart Apache.'
}

# --- 8. Summary -----------------------------------------------------------
Write-Host ''
Write-Host 'Deployment finished.' -ForegroundColor Green
Write-Host "  Frontend: http://localhost$basePath" -ForegroundColor White
Write-Host '  API:      http://localhost/api/v1  (proxied to http://127.0.0.1:8000)' -ForegroundColor White
Write-Host '  Backend:  start it with  powershell -ExecutionPolicy Bypass -File .\scripts\start-backend.ps1' -ForegroundColor White
Write-Host '  Apache:   must be running, with the Include line from docs/XAMPP-LOCALHOST-SETUP.md' -ForegroundColor White
exit 0
