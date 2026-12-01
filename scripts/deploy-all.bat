@echo off
REM ===========================================================================
REM  Club Management System - full workflow (validate, deploy, publish)
REM ---------------------------------------------------------------------------
REM  Double-click this file, or run it from a terminal:
REM      scripts\deploy-all.bat
REM      scripts\deploy-all.bat -SkipGitHub    (local XAMPP only)
REM
REM  Steps, each with its own confirmation:
REM    1. validate the project (type check, frontend tests, backend tests)
REM    2. build and deploy to XAMPP (previous build is backed up)
REM    3. show the Git changes
REM    4. ask before committing and pushing to GitHub
REM
REM  If a step fails, the workflow stops immediately.
REM  Settings: scripts\deployment.config.ps1
REM ===========================================================================
setlocal
chcp 65001 >nul
cd /d "%~dp0.."

echo.
echo ============================================================
echo  Club Management System - full deployment workflow
echo ============================================================
echo.

powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0deploy-all.ps1" %*
set "EXITCODE=%ERRORLEVEL%"

echo.
if not "%EXITCODE%"=="0" (
    echo [FAILED] A step failed, so the workflow stopped.
    echo          Nothing further was committed or pushed.
    echo          Help: docs\deployment\TROUBLESHOOTING.md
    echo.
    pause
    exit /b %EXITCODE%
)

echo [OK] All steps finished.
echo.
pause
exit /b 0
