@echo off
setlocal
PowerShell -NoProfile -ExecutionPolicy Bypass -File "%~dp0run_android.ps1" %*
set "EXIT_CODE=%ERRORLEVEL%"
endlocal & exit /b %EXIT_CODE%
