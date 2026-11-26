$ErrorActionPreference = "Stop"
$godot = "$env:LOCALAPPDATA\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe"
$projectRoot = Split-Path -Parent $PSScriptRoot
$outDir = Join-Path $projectRoot "build\android"
$outApk = Join-Path $outDir "KaosArena.apk"

New-Item -ItemType Directory -Force -Path $outDir | Out-Null
Write-Host "KaosArena.apk derleniyor..." -ForegroundColor Cyan
& $godot --headless --path $projectRoot --export-debug "Android" $outApk
if ($LASTEXITCODE -ne 0) {
    Write-Error "APK derleme basarisiz (kod $LASTEXITCODE)"
    exit $LASTEXITCODE
}
$sizeMb = [math]::Round((Get-Item $outApk).Length / 1MB, 1)
Write-Host "APK hazir: $outApk ($sizeMb MB)" -ForegroundColor Green
