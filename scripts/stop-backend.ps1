<#
.SYNOPSIS
    Stops the local FastAPI backend that listens on 127.0.0.1:8000.

.DESCRIPTION
    Finds the process that owns the port and stops it only when it is a Python
    process, so an unrelated service on the same port is never killed.

.PARAMETER Port
    Port the backend listens on. Default: 8000

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\scripts\stop-backend.ps1
#>
[CmdletBinding()]
param(
    [int]$Port = 8000
)

$ErrorActionPreference = 'Stop'

function Write-Ok([string]$Message) { Write-Host "    [OK] $Message" -ForegroundColor Green }
function Write-Warn([string]$Message) { Write-Host "    [!] $Message" -ForegroundColor Yellow }

Write-Host "Stopping the backend on port $Port" -ForegroundColor Cyan

$listeners = @()
try {
    $listeners = @(Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction Stop)
} catch {
    $listeners = @()
}

if ($listeners.Count -eq 0) {
    Write-Ok "Nothing is listening on port $Port."
    exit 0
}

$stopped = 0
foreach ($processId in ($listeners | Select-Object -ExpandProperty OwningProcess -Unique)) {
    $owner = Get-Process -Id $processId -ErrorAction SilentlyContinue
    if (-not $owner) { continue }

    if ($owner.ProcessName -notin @('python', 'pythonw', 'uvicorn')) {
        Write-Warn "PID $processId ($($owner.ProcessName)) is not a Python process; it was left untouched."
        continue
    }

    try {
        Stop-Process -Id $processId -Force
        Write-Ok "Stopped $($owner.ProcessName) (PID $processId)."
        $stopped++
    } catch {
        Write-Warn "Could not stop PID $processId : $($_.Exception.Message)"
    }
}

Start-Sleep -Milliseconds 800

$remaining = @()
try {
    $remaining = @(Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction Stop)
} catch {
    $remaining = @()
}

if ($remaining.Count -gt 0) {
    Write-Warn "Port $Port is still in use. Close the backend window or check the process manually."
    exit 1
}

if ($stopped -eq 0) {
    Write-Warn 'No backend process was stopped.'
} else {
    Write-Ok "Port $Port is free."
}
exit 0
