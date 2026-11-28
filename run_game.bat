@echo off
setlocal
cd /d "%~dp0"
set "GODOT=%~dp0tools\godot\Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" (
  powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\download_godot.ps1"
)
if not exist "%GODOT%" (
  echo Godot 4.7.2 topilmadi.
  pause
  exit /b 1
)
if not exist "%~dp0.godot\global_script_class_cache.cfg" (
  "%GODOT%" --headless --import --path "%~dp0."
)
"%GODOT%" --path "%~dp0." --scene "res://scenes/main_menu.tscn"
endlocal
