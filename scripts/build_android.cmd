@echo off
setlocal
PowerShell -NoProfile -ExecutionPolicy Bypass -File "%~dp0build_android.ps1" %*
exit /b %ERRORLEVEL%
