@echo off
setlocal
cd /d "%~dp0"
if not exist "build\web\index.html" (
    powershell -ExecutionPolicy Bypass -File "%~dp0tools\build_web.ps1"
    if errorlevel 1 pause & exit /b 1
)
start "" cmd /c "timeout /t 1 /nobreak >nul & start http://localhost:8080"
node "%~dp0tools\serve_pwa.mjs" "%~dp0build\web" 8080
pause
