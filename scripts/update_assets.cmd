@echo off
setlocal
PowerShell -NoProfile -ExecutionPolicy Bypass -File "%~dp0update_assets.ps1" %*
exit /b %ERRORLEVEL%
