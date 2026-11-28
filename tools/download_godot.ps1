$ErrorActionPreference = "Stop"
$root = Split-Path -Parent $PSScriptRoot
if ((Split-Path -Leaf $PSScriptRoot) -ne "tools") {
    $destDir = Join-Path $PSScriptRoot "godot"
} else {
    $destDir = Join-Path $PSScriptRoot "godot"
}
New-Item -ItemType Directory -Force -Path $destDir | Out-Null
$exe = Join-Path $destDir "Godot_v4.7.2-stable_win64.exe"
if ((Test-Path $exe) -and ((Get-Item $exe).Length -gt 1000000)) {
    Write-Host "Godot 4.7.2 already present."
    exit 0
}
$zip = Join-Path $destDir "Godot_v4.7.2-stable_win64.exe.zip"
$url = "https://github.com/godotengine/godot-builds/releases/download/4.7.2-stable/Godot_v4.7.2-stable_win64.exe.zip"
Write-Host "Downloading Godot 4.7.2..."
curl.exe -L --retry 4 --retry-delay 2 -o $zip $url
Expand-Archive -Path $zip -DestinationPath $destDir -Force
Write-Host "Godot ready:" $exe
