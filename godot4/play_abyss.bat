@echo off
chcp 65001 >nul
set "GODOT_EXE=%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.8-stable_win64.exe"
if not exist "%GODOT_EXE%" (
    echo [Error] Godot 4.8 executable not found at: %GODOT_EXE%
    pause
    exit /b 1
)
start "" "%GODOT_EXE%" --path "%~dp0." --windowed --resolution 1360x800 "res://scenes/showcase/AbyssDome.tscn"
