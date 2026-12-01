# =============================================================================
# Shared helpers for the deployment scripts.
#
# Dot-source this file; it only defines functions and changes nothing:
#   . (Join-Path $PSScriptRoot 'lib\deployment-common.ps1')
#
# The two variables below capture where this library lives while the file is
# being loaded, so the functions can find scripts\deployment.config.ps1 no
# matter which script called them.
# =============================================================================

$script:DeploymentLibDir = $PSScriptRoot
$script:DeploymentScriptsDir = Split-Path -Parent $PSScriptRoot

function Write-Step {
    param([string]$Message)
    Write-Host "`n==> $Message" -ForegroundColor Cyan
}

function Write-Ok {
    param([string]$Message)
    Write-Host "    [OK] $Message" -ForegroundColor Green
}

function Write-Warn {
    param([string]$Message)
    Write-Host "    [!] $Message" -ForegroundColor Yellow
}

function Write-Info {
    param([string]$Message)
    Write-Host "    $Message"
}

# Stops the script immediately. Never continue after a failed step.
function Stop-Deployment {
    param([string]$Message, [int]$Code = 1)
    Write-Host "`n[ERROR] $Message" -ForegroundColor Red
    exit $Code
}

# Absolute, separator-normalised path without a trailing separator.
function Get-NormalizedPath {
    param([Parameter(Mandatory)][string]$Path)
    $full = [System.IO.Path]::GetFullPath($Path)
    return $full.TrimEnd([char]'\', [char]'/')
}

# True when $Child is $Parent or lives inside it. Case-insensitive because the
# scripts target Windows.
function Test-PathInside {
    param(
        [Parameter(Mandatory)][string]$Child,
        [Parameter(Mandatory)][string]$Parent
    )
    $childPath = (Get-NormalizedPath $Child).Replace('\', '/')
    $parentPath = (Get-NormalizedPath $Parent).Replace('\', '/')
    if ($childPath.Equals($parentPath, [StringComparison]::OrdinalIgnoreCase)) { return $true }
    return $childPath.StartsWith($parentPath + '/', [StringComparison]::OrdinalIgnoreCase)
}

# Loads deployment.config.ps1, fills missing keys with safe defaults and
# resolves the project root to a full path.
function Get-DeploymentSettings {
    param([string]$ConfigPath)

    if ([string]::IsNullOrWhiteSpace($ConfigPath)) {
        $ConfigPath = Join-Path $script:DeploymentScriptsDir 'deployment.config.ps1'
    }
    if (-not (Test-Path -LiteralPath $ConfigPath)) {
        Stop-Deployment "Deployment settings not found: $ConfigPath"
    }

    $settings = & $ConfigPath
    if ($settings -isnot [System.Collections.IDictionary]) {
        Stop-Deployment "deployment.config.ps1 must return a hashtable. Check that the file was not modified incorrectly."
    }

    $defaults = @{
        ProjectRoot        = (Resolve-Path (Join-Path $script:DeploymentScriptsDir '..')).Path
        XamppHtdocsPath    = 'C:\xampp\htdocs'
        AppFolderName      = 'club-management'
        BackendHost        = '127.0.0.1'
        BackendPort        = 8000
        GitHubRemote       = 'origin'
        GitHubBranch       = 'main'
        InstallCommand     = 'npm ci --no-audit --no-fund'
        TypecheckCommand   = 'npm run typecheck'
        TestCommand        = 'npm run test'
        BuildCommand       = 'npm run build'
        BackendTestCommand = '-m pytest -q'
        SkipBackendTests   = $false
        BackupRoot         = 'C:\xampp\backups\club-management'
        KeepBackups        = 5
    }

    foreach ($key in $defaults.Keys) {
        $current = $settings[$key]
        $missing = $false
        if ($null -eq $current) { $missing = $true }
        elseif ($current -is [string] -and [string]::IsNullOrWhiteSpace($current)) { $missing = $true }
        if ($missing) { $settings[$key] = $defaults[$key] }
    }

    $settings.ProjectRoot = (Get-NormalizedPath $settings.ProjectRoot)
    if (-not (Test-Path -LiteralPath $settings.ProjectRoot)) {
        Stop-Deployment "ProjectRoot does not exist: $($settings.ProjectRoot)"
    }
    if (-not (Test-Path -LiteralPath (Join-Path $settings.ProjectRoot 'frontend'))) {
        Stop-Deployment "ProjectRoot does not look like this project (frontend\ is missing): $($settings.ProjectRoot)"
    }

    return $settings
}

# Refuses dangerous deployment paths before anything is created or deleted.
function Assert-SafeDeploymentTargets {
    param(
        [Parameter(Mandatory)]$Settings,
        [Parameter(Mandatory)][string]$HtdocsPath,
        [Parameter(Mandatory)][string]$AppFolderName,
        [Parameter(Mandatory)][string]$BackupRoot
    )

    if ($AppFolderName -notmatch '^[A-Za-z0-9._-]+$' -or $AppFolderName -in @('.', '..')) {
        Stop-Deployment "AppFolderName must be a simple folder name (letters, digits, dot, dash, underscore): '$AppFolderName'"
    }
    if (-not (Test-Path -LiteralPath $HtdocsPath)) {
        Stop-Deployment "XAMPP htdocs was not found: $HtdocsPath. Install XAMPP or fix XamppHtdocsPath in scripts\deployment.config.ps1."
    }

    $htdocs = Get-NormalizedPath $HtdocsPath
    $target = Get-NormalizedPath (Join-Path $HtdocsPath $AppFolderName)
    $backup = Get-NormalizedPath $BackupRoot
    $project = Get-NormalizedPath $Settings.ProjectRoot

    if (-not (Test-PathInside -Child $target -Parent $htdocs) -or $target.Equals($htdocs, [StringComparison]::OrdinalIgnoreCase)) {
        Stop-Deployment "Refusing to deploy into the htdocs root itself: $target"
    }
    if ($target.Equals([System.IO.Path]::GetPathRoot($target).TrimEnd('\'), [StringComparison]::OrdinalIgnoreCase)) {
        Stop-Deployment "Refusing to deploy into a drive root: $target"
    }
    if ($target.Equals($project, [StringComparison]::OrdinalIgnoreCase) -or (Test-PathInside -Child $project -Parent $target)) {
        Stop-Deployment "Refusing to deploy over the project folder: $target"
    }
    if ($backup.Equals($target, [StringComparison]::OrdinalIgnoreCase) -or (Test-PathInside -Child $backup -Parent $target)) {
        Stop-Deployment "BackupRoot must be outside the deployed folder. Move it away from $target."
    }
    if ($backup.Equals($project, [StringComparison]::OrdinalIgnoreCase)) {
        Stop-Deployment "BackupRoot must not be the project folder."
    }

    return @{ Htdocs = $htdocs; Target = $target; Backup = $backup }
}

# Runs a shell command in a directory and returns its exit code. The command
# comes from the local settings file, never from the network.
function Invoke-CommandIn {
    param(
        [Parameter(Mandatory)][string]$Command,
        [Parameter(Mandatory)][string]$WorkingDirectory,
        [Parameter(Mandatory)][string]$Description
    )

    Write-Step $Description
    if (-not (Test-Path -LiteralPath $WorkingDirectory)) {
        Stop-Deployment "Working folder not found: $WorkingDirectory"
    }

    Push-Location -LiteralPath $WorkingDirectory
    try {
        Write-Info "Running: $Command"
        try {
            # Capture the output and show it, so the function's return value is
            # only the exit code (not the command's stdout).
            $output = @(Invoke-Expression $Command 2>&1)
            $code = $LASTEXITCODE
            foreach ($line in $output) { Write-Host $line }
        } catch {
            Write-Warn "The command could not run: $($_.Exception.Message)"
            $code = 1
        }
    } finally {
        Pop-Location
    }
    if ($null -eq $code) { $code = 0 }
    return $code
}

# Finds the project's backend interpreter (Windows venv layout first).
function Get-BackendPython {
    param([Parameter(Mandatory)]$Settings)
    $backendDir = Join-Path $Settings.ProjectRoot 'backend'
    $candidates = @(
        (Join-Path $backendDir '.venv\Scripts\python.exe'),
        (Join-Path $backendDir '.venv/bin/python')
    )
    foreach ($candidate in $candidates) {
        if (Test-Path -LiteralPath $candidate) { return $candidate }
    }
    return $null
}

# Type check, unit tests and production build for the frontend, plus the
# backend test suite when its virtual environment exists.
function Invoke-ProjectValidation {
    param(
        [Parameter(Mandatory)]$Settings,
        [switch]$IncludeFrontendBuild,
        [switch]$SkipFrontendTests
    )

    $frontendDir = Join-Path $Settings.ProjectRoot 'frontend'
    if (-not (Test-Path -LiteralPath (Join-Path $frontendDir 'package.json'))) {
        Stop-Deployment "frontend\package.json was not found in $($Settings.ProjectRoot)"
    }
    if (-not (Test-Path -LiteralPath (Join-Path $frontendDir 'node_modules'))) {
        Stop-Deployment "frontend\node_modules is missing. Run npm ci in frontend\ (scripts\build-and-deploy-xampp.ps1 does it automatically), then try again."
    }

    $typecheckExit = Invoke-CommandIn -Command $Settings.TypecheckCommand -WorkingDirectory $frontendDir -Description 'Frontend type check'
    if ($typecheckExit -ne 0) {
        Stop-Deployment "The frontend type check failed (exit code $typecheckExit). Nothing was deployed or committed."
    }
    Write-Ok 'Type check passed.'

    if (-not $SkipFrontendTests) {
        $testExit = Invoke-CommandIn -Command $Settings.TestCommand -WorkingDirectory $frontendDir -Description 'Frontend unit tests'
        if ($testExit -ne 0) {
            Stop-Deployment "The frontend tests failed (exit code $testExit). Nothing was deployed or committed."
        }
        Write-Ok 'Frontend tests passed.'
    }

    if ($IncludeFrontendBuild) {
        $buildExit = Invoke-CommandIn -Command $Settings.BuildCommand -WorkingDirectory $frontendDir -Description 'Frontend production build'
        if ($buildExit -ne 0) {
            Stop-Deployment "The frontend build failed (exit code $buildExit). Nothing was deployed or committed."
        }
        Write-Ok 'Build passed.'
    }

    if ($Settings.SkipBackendTests) {
        Write-Warn 'Backend tests are disabled in scripts\deployment.config.ps1 (SkipBackendTests).'
        return
    }

    $python = Get-BackendPython -Settings $Settings
    if (-not $python) {
        Write-Warn 'backend\.venv was not found, so the backend tests were NOT run.'
        Write-Info 'Create it once: cd backend; py -3.11 -m venv .venv; .\.venv\Scripts\python.exe -m pip install -e ".[dev]"'
        return
    }

    $backendDir = Join-Path $Settings.ProjectRoot 'backend'
    Write-Step 'Backend tests'
    Push-Location -LiteralPath $backendDir
    try {
        Write-Info "Running: $python $($Settings.BackendTestCommand)"
        & $python $Settings.BackendTestCommand.Split(' ')
        $backendExit = $LASTEXITCODE
    } finally {
        Pop-Location
    }
    if ($backendExit -ne 0) {
        Stop-Deployment "The backend tests failed (exit code $backendExit). Nothing was deployed or committed."
    }
    Write-Ok 'Backend tests passed.'
}

# Asks before a destructive or public step. -Yes answers "yes" without asking.
function Confirm-Action {
    param(
        [Parameter(Mandatory)][string]$Question,
        [switch]$AssumeYes
    )
    if ($AssumeYes) {
        Write-Info 'Confirmed automatically (-Yes).'
        return $true
    }
    $answer = Read-Host "$Question [y/N]"
    return ($answer -match '^(y|yes)$')
}
