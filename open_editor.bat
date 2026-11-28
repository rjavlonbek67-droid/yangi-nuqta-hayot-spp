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
"%GODOT%" --editor --path "%~dp0."
endlocal
