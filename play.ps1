# The Other Lives — update and play (one command).
# This script exists because launching the game before the texture import
# finishes leaves a black screen (HUD only, no world). It pulls the latest
# code, cleanly reimports every texture, VERIFIES the import actually
# finished, and only then launches the game. If the import did not finish,
# it stops and tells you instead of launching into an empty world.
#
# Usage (from the repo folder, in PowerShell):
#   .\play.ps1
# If PowerShell blocks scripts ("running scripts is disabled"), run instead:
#   powershell -ExecutionPolicy Bypass -File .\play.ps1
#
# Expected texture count. Update this when a push adds new textures.
$ExpectedCtex = 189
$GodotExe = "$HOME\Downloads\Godot\Godot_v4.4.1-stable_win64.exe"

Set-Location $PSScriptRoot

Write-Host "== The Other Lives: update and play ==" -ForegroundColor Cyan

Write-Host "[1/4] Pulling latest code..." -ForegroundColor Yellow
git pull origin main
if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: git pull failed. Fix your connection / repo state and run .\play.ps1 again." -ForegroundColor Red
    exit 1
}

Write-Host "[2/4] Removing old import cache..." -ForegroundColor Yellow
Remove-Item -Recurse -Force .godot -ErrorAction SilentlyContinue

Write-Host "[3/4] Importing textures (this takes a while — do not close this window)..." -ForegroundColor Yellow
& $GodotExe --headless --path . --import --quit
if ($LASTEXITCODE -ne 0) {
    Write-Host "ERROR: the Godot import exited with code $LASTEXITCODE. Run .\play.ps1 again." -ForegroundColor Red
    exit 1
}

$Count = 0
if (Test-Path .godot\imported) {
    $Count = (Get-ChildItem .godot\imported -Filter *.ctex).Count
}
Write-Host "Imported textures: $Count (expected $ExpectedCtex)" -ForegroundColor Yellow
if ($Count -lt $ExpectedCtex) {
    Write-Host "ERROR: the import did not finish ($Count of $ExpectedCtex textures)." -ForegroundColor Red
    Write-Host "Do NOT launch the game yet — you would get a black screen with only the HUD." -ForegroundColor Red
    Write-Host "Run .\play.ps1 again so the import can complete." -ForegroundColor Red
    exit 1
}

Write-Host "[4/4] Import verified ($Count textures). Launching the game..." -ForegroundColor Green
& $GodotExe --path .
