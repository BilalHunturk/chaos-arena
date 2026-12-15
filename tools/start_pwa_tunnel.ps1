param(
    [int]$Port = 8080,
    [switch]$WithGameServer,
    [int]$GamePort = 7777
)

$ErrorActionPreference = "Stop"
$projectRoot = Split-Path -Parent $PSScriptRoot
$webDir = Join-Path $projectRoot "build\web"
$indexHtml = Join-Path $webDir "index.html"

if (-not (Test-Path $indexHtml)) {
    Write-Host "build\web\index.html bulunamadi, once derleniyor..." -ForegroundColor Yellow
    & (Join-Path $PSScriptRoot "build_web.ps1")
}

$cf = Get-Command cloudflared -ErrorAction SilentlyContinue
if (-not $cf) {
    Write-Host "cloudflared kurulu degil. Yerel sunucu baslatiliyor (http://localhost:$Port)..." -ForegroundColor Yellow
    node (Join-Path $PSScriptRoot "serve_pwa.mjs") $webDir $Port
    exit $LASTEXITCODE
}

Write-Host "1/2 Yerel PWA HTTP sunucusu baslatiliyor (port $Port)..." -ForegroundColor Cyan
$nodeProc = Start-Process -FilePath "node" -ArgumentList "`"$(Join-Path $PSScriptRoot 'serve_pwa.mjs')`"","`"$webDir`"","$Port" -PassThru -NoNewWindow
Start-Sleep -Seconds 1

$gameProc = $null
if ($WithGameServer) {
    $godot = "$env:LOCALAPPDATA\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe"
    if (Test-Path $godot) {
        Write-Host "Oyun sunucusu (WebSocket port $GamePort) aciliyor..." -ForegroundColor Cyan
        $gameProc = Start-Process -FilePath $godot -ArgumentList "--headless","--path","`"$projectRoot`"","--","--server","--port=$GamePort" -PassThru -NoNewWindow
    }
}

Write-Host "2/2 Telefondan PWA kurabilmek icin HTTPS (Cloudflare) tuneli aciliyor..." -ForegroundColor Green
Write-Host "Asagida cikan https://....trycloudflare.com linkini telefonda acip 'Ana Ekrana Ekle / Yukle' diyebilirsiniz!" -ForegroundColor Yellow
try {
    & $cf.Source tunnel --url "http://127.0.0.1:$Port"
} finally {
    if ($nodeProc -and -not $nodeProc.HasExited) { Stop-Process -Id $nodeProc.Id -Force }
    if ($gameProc -and -not $gameProc.HasExited) { Stop-Process -Id $gameProc.Id -Force }
}
