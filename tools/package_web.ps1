# Kemas hasil export Web Godot menjadi zip untuk diunggah ke portal PlayLoop.
# Pakai:  powershell -ExecutionPolicy Bypass -File tools/package_web.ps1
# Syarat PlayLoop: index.html di akar zip, paling besar 10 MB setelah di-zip.

$root = Split-Path -Parent $PSScriptRoot
$src  = Join-Path $root "build\web"
$zip  = Join-Path $root "build\game.zip"
$batasMB = 10

if (-not (Test-Path (Join-Path $src "index.html"))) {
    Write-Host "build\web\index.html tidak ada. Export dulu dari Godot: Project > Export > Web." -ForegroundColor Red
    exit 1
}

# Buang berkas yang tidak berguna untuk game agar zip lebih kecil.
Get-ChildItem $src -Include *.map, *.icon.png, *.apple-touch-icon.png -Recurse -ErrorAction SilentlyContinue | Remove-Item -Force

if (Test-Path $zip) { Remove-Item $zip -Force }
Compress-Archive -Path (Join-Path $src "*") -DestinationPath $zip -CompressionLevel Optimal

$mb = [math]::Round((Get-Item $zip).Length / 1MB, 2)
Write-Host ""
Write-Host "Isi zip:"
Get-ChildItem $src | ForEach-Object { "  {0,-40} {1,8:N2} MB" -f $_.Name, ($_.Length / 1MB) }
Write-Host ""
if ($mb -gt $batasMB) {
    Write-Host "game.zip = $mb MB  (LEBIH dari batas $batasMB MB juri)" -ForegroundColor Yellow
} else {
    Write-Host "game.zip = $mb MB  (di bawah batas $batasMB MB)" -ForegroundColor Green
}
Write-Host $zip
