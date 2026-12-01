@echo off
REM ===========================================================================
REM  Club Management System - build and deploy the frontend to XAMPP
REM ---------------------------------------------------------------------------
REM  Double-click this file, or run it from a terminal:
REM      scripts\deploy-xampp.bat
REM      scripts\deploy-xampp.bat -Rollback      (restore the previous build)
REM
REM  It builds frontend\dist and copies only the production build into
REM  C:\xampp\htdocs\club-management\, after backing up the version that is
REM  already there. Backend files, .env files and databases are never touched.
REM
REM  All settings (paths, commands) are in scripts\deployment.config.ps1.
REM ===========================================================================
setlocal
chcp 65001 >nul
cd /d "%~dp0.."

echo.
echo ============================================================
echo  Club Management System - XAMPP deployment
echo ============================================================
echo.

powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0build-and-deploy-xampp.ps1" %*
set "EXITCODE=%ERRORLEVEL%"

echo.
if not "%EXITCODE%"=="0" (
    echo [FAILED] The deployment did not finish. Read the error above.
    echo          The previous deployed version is still in place.
    echo          Help: docs\deployment\TROUBLESHOOTING.md
    echo.
    pause
    exit /b %EXITCODE%
)

echo [OK] Deployment finished.
echo      Open: http://localhost/club-management/
echo      If the page looks old, press Ctrl+F5 in the browser.
echo.
pause
exit /b 0
