@echo off
setlocal
cd /d "%~dp0"
set "GODOT=%~dp0tools\godot\Godot_v4.7.2-stable_win64_console.exe"
if not exist "%GODOT%" (
  powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\download_godot.ps1"
)
if not exist "%~dp0.godot\global_script_class_cache.cfg" (
  "%GODOT%" --headless --import --path "%~dp0."
)
"%GODOT%" --headless --path "%~dp0." res://tests/phase1_test.tscn
exit /b %ERRORLEVEL%
