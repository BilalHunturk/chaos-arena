# Kaos Arena — Ev Sunucusu + Cloudflare Tüneli Başlatıcı
# Kullanım: powershell -ExecutionPolicy Bypass -File tools\start_server_tunnel.ps1 [-Port 7777] [-Code K7PR]
param(
    [int]$Port = 7777,
    [string]$Code = ""
)

$Godot = $env:GODOT
if (-not $Godot) {
    $Godot = "C:\Users\HateM\AppData\Local\Programs\Godot\Godot_v4.7.2-stable_win64_console.exe"
}
$Repo = Split-Path -Parent $PSScriptRoot
$ArgsList = @("--headless", "--path", $Repo, "--", "--server", "--port=$Port")
if ($Code -ne "") { $ArgsList += "--code=$Code" }

Write-Host "Kaos Arena ekransız sunucusu başlatılıyor (port $Port)..." -ForegroundColor Yellow
$srv = Start-Process -FilePath $Godot -ArgumentList $ArgsList -PassThru -NoNewWindow

try {
    $cf = Get-Command cloudflared -ErrorAction SilentlyContinue
    if ($cf) {
        Write-Host "Cloudflare Tüneli açılıyor — çıkan https://...trycloudflare.com adresini wss://... olarak paylaş!" -ForegroundColor Cyan
        & cloudflared tunnel --url "http://127.0.0.1:$Port"
    } else {
        Write-Host "cloudflared kurulu değil (sadece aynı Wi-Fi'da oynanabilir). Kurmak için: winget install Cloudflare.cloudflared" -ForegroundColor DarkYellow
        Write-Host "Sunucu çalışıyor. Durdurmak için Ctrl+C."
        $srv.WaitForExit()
    }
} finally {
    if ($srv -and -not $srv.HasExited) {
        Stop-Process -Id $srv.Id -Force -ErrorAction SilentlyContinue
    }
}
