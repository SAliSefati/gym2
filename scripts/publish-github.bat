@echo off
REM ===========================================================================
REM  Club Management System - validate and publish to GitHub
REM ---------------------------------------------------------------------------
REM  Double-click this file, or run it from a terminal:
REM      scripts\publish-github.bat
REM
REM  What it does, in order:
REM    1. checks that Git is installed and you are on the configured branch
REM    2. refuses to continue if GitHub has commits you do not have
REM    3. refuses to commit .env, databases, node_modules, dist, venv or keys
REM    4. runs type check, frontend tests, the build and the backend tests
REM    5. shows the exact changes and asks you for a commit message
REM    6. asks for confirmation, then commits and pushes (never force)
REM
REM  Nothing is committed or pushed without your confirmation.
REM  Settings: scripts\deployment.config.ps1
REM ===========================================================================
setlocal
chcp 65001 >nul
cd /d "%~dp0.."

echo.
echo ============================================================
echo  Club Management System - publish to GitHub
echo ============================================================
echo.

powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0publish-github.ps1" %*
set "EXITCODE=%ERRORLEVEL%"

echo.
if not "%EXITCODE%"=="0" (
    echo [FAILED] Nothing was pushed. Read the error above.
    echo          Help: docs\deployment\TROUBLESHOOTING.md
    echo.
    pause
    exit /b %EXITCODE%
)

echo [OK] Publishing finished.
echo.
pause
exit /b 0
