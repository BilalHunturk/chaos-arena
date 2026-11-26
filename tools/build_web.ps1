param(
    [switch]$Serve
)

$ErrorActionPreference = "Stop"
$godot = "$env:LOCALAPPDATA\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe"
$projectRoot = Split-Path -Parent $PSScriptRoot
$outDir = Join-Path $projectRoot "build\web"
$outHtml = Join-Path $outDir "index.html"

if (-not (Test-Path $godot)) {
    Write-Error "Godot 4.7.2 bulunamadi: $godot"
    exit 1
}

$tplDir = Join-Path $env:APPDATA "Godot\export_templates\4.7.2.stable"
$webZip = Join-Path $tplDir "web_nothreads_release.zip"
if (-not (Test-Path $webZip)) {
    Write-Host "Godot 4.7.2 Web export sablonu henuz kurulu degil." -ForegroundColor Yellow
    Write-Host "Kurulum icin Godot Editor'u acin:" -ForegroundColor Cyan
    Write-Host "  Editor -> Manage Export Templates -> Download and Install" -ForegroundColor White
    Write-Host "Kurulum bitince bu scripti tekrar calistirin: .\tools\build_web.ps1 -Serve" -ForegroundColor Green
    exit 2
}

New-Item -ItemType Directory -Force -Path $outDir | Out-Null
Write-Host "Web (HTML5 + PWA) derleniyor..." -ForegroundColor Cyan
& $godot --headless --path $projectRoot --export-release "Web (Safari & Android)" $outHtml
if ($LASTEXITCODE -ne 0) {
    Write-Error "Web export basarisiz (kod $LASTEXITCODE)"
    exit $LASTEXITCODE
}

Write-Host "Web build hazir: $outHtml" -ForegroundColor Green
if ($Serve) {
    Write-Host "Yerel HTTP sunucu aciliyor: http://localhost:8080" -ForegroundColor Cyan
    Push-Location $outDir
    try {
        python -m http.server 8080
    } finally {
        Pop-Location
    }
}
