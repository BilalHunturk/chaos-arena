@echo off
setlocal
set "GODOT=%LOCALAPPDATA%\Programs\Godot\Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" (
    echo Godot bulunamadi: "%GODOT%"
    pause
    exit /b 1
)
start "" "%GODOT%" --path "%~dp0."
