@echo off
chcp 65001 >nul
set "GODOT=%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.8-stable_win64.exe"
start "" "%GODOT%" --path "%~dp0." --windowed --resolution 1360x800 "res://scenes/showcase/MirageTemple.tscn"
