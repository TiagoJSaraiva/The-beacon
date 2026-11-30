<#
.SYNOPSIS
  Gera o build de debug para testes (fluxo .agents/fluxos/buildar.md, decisão 0042).
.DESCRIPTION
  1. Apaga dist/debug, para o build não herdar arquivos de debug de testes anteriores.
  2. Exporta o preset "Windows Desktop" em modo debug para dist/debug/TheBeacon.exe.
  3. Escreve ao lado do executável os arquivos de debug com os valores do projeto
     (lighthouse_debug.txt e balance_debug.json, por scripts/write_debug_files.gd) e copia
     scripts/build/LEIA-ME.txt.
  4. Abre o executável sem janela por alguns quadros e reprova se houver erro de script.
  5. Compacta a pasta em dist/TheBeacon-debug-AAAA-MM-DD.zip (arquivos na raiz do zip).
  O log do export fica em dist/export-debug.log.
.EXAMPLE
  powershell -NoProfile -ExecutionPolicy Bypass -File scripts/build.ps1
#>
$root = Split-Path -Parent $PSScriptRoot
$dist = Join-Path $root "dist"
$out = Join-Path $dist "debug"
$exe = Join-Path $out "TheBeacon.exe"
$console = Join-Path $out "TheBeacon.console.exe"
$log = Join-Path $dist "export-debug.log"
$zip = Join-Path $dist ("TheBeacon-debug-{0}.zip" -f (Get-Date -Format "yyyy-MM-dd"))
# Quadros que o executável roda no teste rápido: o bastante para abrir o menu principal.
$smokeFrames = 200

function Stop-Build([string]$Message) {
    Write-Host "ERRO: $Message" -ForegroundColor Red
    exit 1
}

function Write-Step([string]$Name) {
    Write-Host "`n== $Name ==" -ForegroundColor Cyan
}

if (-not $env:GODOT_PATH -or -not (Test-Path $env:GODOT_PATH)) {
    Stop-Build "GODOT_PATH não aponta para o executável do Godot."
}

Write-Step "Pasta limpa"
if (Test-Path $out) { Remove-Item -Recurse -Force $out }
New-Item -ItemType Directory -Force $out | Out-Null
Write-Host $out

Write-Step "Export de debug"
$exportOutput = & $env:GODOT_PATH --headless --path $root --export-debug "Windows Desktop" $exe 2>&1 | Out-String
Set-Content -Path $log -Value $exportOutput -Encoding utf8
foreach ($file in @($exe, $console, (Join-Path $out "TheBeacon.pck"))) {
    if (-not (Test-Path $file)) { Stop-Build "o export não gerou $file (log em $log)" }
}
Write-Host "OK (log em $log)"

Write-Step "Arquivos de debug e LEIA-ME"
$writer = Join-Path $PSScriptRoot "write_debug_files.gd"
$writerOutput = & $env:GODOT_PATH --headless --path $root --script $writer -- $out 2>&1 | Out-String
if ($LASTEXITCODE -ne 0) {
    Write-Host $writerOutput
    Stop-Build "não deu para escrever os arquivos de debug."
}
Copy-Item (Join-Path $PSScriptRoot "build\LEIA-ME.txt") (Join-Path $out "LEIA-ME.txt")
Get-ChildItem $out | ForEach-Object { Write-Host $_.Name }

Write-Step "Teste rápido do executável"
$smokeOutput = & $console --headless --quit-after $smokeFrames 2>&1 | Out-String
if ($smokeOutput -match 'SCRIPT ERROR|Parse Error|Failed to load script') {
    Write-Host $smokeOutput
    Stop-Build "o executável abriu com erro de script."
}
Write-Host "OK"

Write-Step "Zip"
if (Test-Path $zip) { Remove-Item -Force $zip }
Compress-Archive -Path (Join-Path $out "*") -DestinationPath $zip -CompressionLevel Optimal
if (-not (Test-Path $zip)) { Stop-Build "o zip não foi criado." }
$sizeMb = [math]::Round((Get-Item $zip).Length / 1MB)
Write-Host "BUILD OK: $zip ($sizeMb MB)" -ForegroundColor Green
exit 0
