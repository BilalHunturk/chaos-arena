@echo off
setlocal
cd /d "%~dp0"
powershell -ExecutionPolicy Bypass -File "%~dp0tools\start_pwa_tunnel.ps1" -Port 8080
pause
