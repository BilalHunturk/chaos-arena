param(
    [switch]$Serve,
    [int]$Port = 8080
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

New-Item -ItemType Directory -Force -Path $outDir | Out-Null
Write-Host "Web (HTML5 + PWA) derleniyor..." -ForegroundColor Cyan
& $godot --headless --path $projectRoot --export-release "Web (Safari & Android)" $outHtml
if ($LASTEXITCODE -ne 0) {
    Write-Error "Web export basarisiz (kod $LASTEXITCODE)"
    exit $LASTEXITCODE
}

# Chrome/Android PWA gereksinimleri icin 192x192 ikon ve maskable/id alanlarini manifeste ekle
$icon192Src = Join-Path $projectRoot "web\icon-192.png"
if (Test-Path $icon192Src) {
    Copy-Item $icon192Src (Join-Path $outDir "index.192x192.png") -Force
}
$manifestPath = Join-Path $outDir "index.manifest.json"
if (Test-Path $manifestPath) {
    $m = Get-Content $manifestPath -Raw -Encoding UTF8 | ConvertFrom-Json
    $m | Add-Member -NotePropertyName "id" -NotePropertyValue "./" -Force
    $m | Add-Member -NotePropertyName "short_name" -NotePropertyValue "Kaos Arena" -Force
    $m | Add-Member -NotePropertyName "description" -NotePropertyValue "3v3 Kaotik Bayrak Kapma Arenasi" -Force
    $m | Add-Member -NotePropertyName "theme_color" -NotePropertyValue "#1c1922" -Force
    $icons = @()
    if ($m.icons) {
        foreach ($ic in $m.icons) {
            $icons += [PSCustomObject]@{ src = $ic.src; sizes = $ic.sizes; type = $ic.type; purpose = "any maskable" }
        }
    }
    if (Test-Path (Join-Path $outDir "index.192x192.png")) {
        $icons += [PSCustomObject]@{ src = "index.192x192.png"; sizes = "192x192"; type = "image/png"; purpose = "any maskable" }
    }
    $m.icons = $icons
    $m | ConvertTo-Json -Depth 6 | Set-Content -Path $manifestPath -Encoding UTF8
}

Write-Host "PWA build hazir: $outHtml" -ForegroundColor Green
if ($Serve) {
    node (Join-Path $PSScriptRoot "serve_pwa.mjs") $outDir $Port
}
