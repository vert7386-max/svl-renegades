@echo off
rem Usage: play_stage.bat res://scenes/stages/MyStage.tscn
set GODOT=%LOCALAPPDATA%\Microsoft\WinGet\Packages\GodotEngine.GodotEngine_Microsoft.Winget.Source_8wekyb3d8bbwe\Godot_v4.8-stable_win64.exe
if "%~1"=="" (
  echo Usage: play_stage.bat res://scenes/stages/MyStage.tscn
  exit /b 1
)
"%GODOT%" --path "%~dp0" -- --svl-autostart --svl-scene=%1
