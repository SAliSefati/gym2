<#
.SYNOPSIS
    Starts the FastAPI backend on 127.0.0.1:8000 for local XAMPP development.

.DESCRIPTION
    Apache serves the built frontend and forwards /api to this process; Apache
    itself never runs Python.

    The script:
      * verifies Python and the project's virtual environment,
      * verifies that the backend dependencies are importable,
      * refuses to start a second instance when the port is already in use,
      * applies the Alembic migrations (additive only; no data is deleted), and
      * runs Uvicorn bound to 127.0.0.1 so the API is not exposed on the network.

.PARAMETER Port
    Port for Uvicorn. Default: 8000 (the port Apache proxies to).

.PARAMETER Reload
    Enable Uvicorn auto-reload for backend development.

.PARAMETER SkipMigrations
    Do not run "alembic upgrade head" before starting.

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\scripts\start-backend.ps1

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\scripts\start-backend.ps1 -Reload
#>
[CmdletBinding()]
param(
    [int]$Port = 8000,
    [switch]$Reload,
    [switch]$SkipMigrations
)

$ErrorActionPreference = 'Stop'

function Write-Step([string]$Message) { Write-Host "`n==> $Message" -ForegroundColor Cyan }
function Write-Ok([string]$Message) { Write-Host "    [OK] $Message" -ForegroundColor Green }
function Write-Warn([string]$Message) { Write-Host "    [!] $Message" -ForegroundColor Yellow }
function Fail([string]$Message) {
    Write-Host "`n[ERROR] $Message" -ForegroundColor Red
    exit 1
}

$projectRoot = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$backendDir = Join-Path $projectRoot 'backend'
$venvPython = Join-Path $backendDir '.venv\Scripts\python.exe'

if (-not (Test-Path -LiteralPath $backendDir)) { Fail "The backend folder was not found: $backendDir" }

# --- 1. Virtual environment ------------------------------------------------
Write-Step 'Checking the Python virtual environment'
if (-not (Test-Path -LiteralPath $venvPython)) {
    Fail @"
The project virtual environment is missing:
  $venvPython

Create it once and install the backend:
  cd "$backendDir"
  py -3.11 -m venv .venv
  .\.venv\Scripts\python.exe -m pip install --upgrade pip
  .\.venv\Scripts\python.exe -m pip install -e ".[dev]"

Then run this script again.
"@
}

$pythonVersion = (& $venvPython --version 2>&1) -join ' '
if ($LASTEXITCODE -ne 0) {
    Fail "The virtual environment Python does not run: $pythonVersion"
}
Write-Ok "Using $venvPython ($pythonVersion)"

# --- 2. Dependencies -------------------------------------------------------
Write-Step 'Verifying backend dependencies'
$dependencyCheck = (& $venvPython -c 'import fastapi, uvicorn, sqlalchemy, alembic, pydantic_settings' 2>&1) -join "`n"
if ($LASTEXITCODE -ne 0) {
    Fail @"
The backend dependencies are missing or broken:
$dependencyCheck

Install them with:
  cd "$backendDir"
  .\.venv\Scripts\python.exe -m pip install -e ".[dev]"
"@
}
Write-Ok 'fastapi, uvicorn, sqlalchemy, alembic and pydantic-settings are importable.'

# --- 3. Avoid a duplicate instance ----------------------------------------
Write-Step "Checking port $Port"
$listeners = @()
try {
    $listeners = @(Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction Stop)
} catch {
    $listeners = @()
}

if ($listeners.Count -gt 0) {
    foreach ($processId in ($listeners | Select-Object -ExpandProperty OwningProcess -Unique)) {
        $owner = Get-Process -Id $processId -ErrorAction SilentlyContinue
        $ownerName = if ($owner) { $owner.ProcessName } else { 'unknown process' }
        Write-Warn "Port $Port is already in use by $ownerName (PID $processId)."
    }
    Write-Ok 'A backend appears to be running already; this script did not start a second one.'
    Write-Host "    Stop it with: powershell -ExecutionPolicy Bypass -File .\scripts\stop-backend.ps1 -Port $Port" -ForegroundColor Yellow
    Write-Host "    Health check: Invoke-WebRequest http://127.0.0.1:$Port/health" -ForegroundColor Yellow
    exit 0
}
Write-Ok "Port $Port is free."

# --- 4. Configuration ------------------------------------------------------
Write-Step 'Checking backend configuration'
$envFile = Join-Path $backendDir '.env'
if (-not (Test-Path -LiteralPath $envFile)) {
    Write-Warn "backend\.env does not exist; the defaults in app\core\config.py are used."
    Write-Host "    Recommended: Copy-Item `"$backendDir\.env.example`" `"$envFile`" and set a real SECRET_KEY." -ForegroundColor Yellow
} else {
    Write-Ok 'backend\.env found.'
}

# --- 5. Migrations (additive; existing data is preserved) -----------------
if ($SkipMigrations) {
    Write-Ok 'Database migrations skipped (-SkipMigrations).'
} else {
    Write-Step 'Applying database migrations (alembic upgrade head)'
    Push-Location $backendDir
    try {
        & $venvPython -m alembic upgrade head
        $migrationExit = $LASTEXITCODE
    } finally {
        Pop-Location
    }
    if ($migrationExit -ne 0) {
        Fail "The database migration failed (exit code $migrationExit). The backend was not started. Check DATABASE_URL in backend\.env."
    }
    Write-Ok 'Database schema is up to date.'
}

# --- 6. Start Uvicorn -----------------------------------------------------
Write-Step "Starting FastAPI on http://127.0.0.1:$Port"
Write-Host "    API docs:  http://127.0.0.1:$Port/docs" -ForegroundColor White
Write-Host "    Health:    http://127.0.0.1:$Port/health" -ForegroundColor White
Write-Host '    Apache forwards /api here. Keep this window open; press Ctrl+C to stop.' -ForegroundColor White
Write-Host ''

$uvicornArgs = @('-m', 'uvicorn', 'app.main:app', '--host', '127.0.0.1', '--port', "$Port")
if ($Reload) {
    $uvicornArgs += '--reload'
    Write-Ok 'Auto-reload is enabled.'
}

Push-Location $backendDir
try {
    & $venvPython @uvicornArgs
} finally {
    Pop-Location
}

Write-Host ''
Write-Host 'The backend has stopped.' -ForegroundColor Yellow
exit 0
