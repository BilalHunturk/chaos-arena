@echo off
setlocal
set "GODOT=%LOCALAPPDATA%\Programs\Godot\Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" (
    echo Godot bulunamadi: "%GODOT%"
    pause
    exit /b 1
)
start "" "%GODOT%" --path "%~dp0." -- --host --name=EvSahibi --port=7777 --code=TEST
timeout /t 2 /nobreak >nul
start "" "%GODOT%" --path "%~dp0." -- --join=ws://127.0.0.1:7777 --code=TEST --name=Oyuncu2
