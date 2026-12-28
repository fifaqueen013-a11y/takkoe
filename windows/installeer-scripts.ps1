# Zet kerst-hunt, custom-kleding en admin-items in je txAdmin ESX-server
param([string]$InstallDir = 'C:\FXServer')

$ErrorActionPreference = 'Stop'
$Here = Split-Path -Parent $MyInvocation.MyCommand.Path
$Root = Split-Path -Parent $Here
$Utf8NoBom = New-Object Text.UTF8Encoding $false

$txData = Join-Path $InstallDir 'txData'
$cfgs = @(Get-ChildItem -Path $txData -Filter 'server.cfg' -Recurse -Depth 2 -ErrorAction SilentlyContinue)

if ($cfgs.Count -eq 0) {
    Write-Host "Geen server.cfg gevonden in $txData." -ForegroundColor Red
    Write-Host 'Start eerst start-server.bat en installeer de ESX Legacy recipe in txAdmin.'
    exit 1
}

$cfg = $cfgs[0]
if ($cfgs.Count -gt 1) {
    for ($i = 0; $i -lt $cfgs.Count; $i++) { Write-Host "[$($i + 1)] $($cfgs[$i].FullName)" }
    $choice = [int](Read-Host 'Welke server?')
    $cfg = $cfgs[$choice - 1]
}

$serverData = $cfg.Directory.FullName
$dest = Join-Path $serverData 'resources\[kerst]'
New-Item -ItemType Directory -Force -Path $dest | Out-Null
Write-Host "Server: $serverData"

$cfgText = [IO.File]::ReadAllText($cfg.FullName)
$added = @()

foreach ($name in @('kerst-hunt', 'custom-kleding', 'admin-items')) {
    $src = Join-Path $Root $name
    if (-not (Test-Path $src)) { continue }

    $target = Join-Path $dest $name
    if (Test-Path $target) { Remove-Item $target -Recurse -Force }
    Copy-Item $src $target -Recurse -Force
    Write-Host "Gekopieerd: $name" -ForegroundColor Green

    if ($cfgText -notmatch "(?m)^\s*ensure\s+$([regex]::Escape($name))\s*$") { $added += "ensure $name" }
}

if ($added.Count -gt 0) {
    $cfgText = $cfgText.TrimEnd() + "`r`n`r`n# Eigen scripts`r`n" + ($added -join "`r`n") + "`r`n"
    [IO.File]::WriteAllText($cfg.FullName, $cfgText, $Utf8NoBom)
    Write-Host 'server.cfg bijgewerkt.' -ForegroundColor Green
}

$kerstConfig = Join-Path $dest 'kerst-hunt\config.lua'
if (Test-Path $kerstConfig) {
    $answer = Read-Host 'Kerstmannen altijd laten verschijnen (testmodus, nodig nu de datums voorbij zijn)? (J/N)'
    $text = [IO.File]::ReadAllText($kerstConfig)
    if ($answer -match '^[jJyY]') {
        $text = $text -replace 'testModus = false', 'testModus = true'
    } else {
        $text = $text -replace 'testModus = true', 'testModus = false'
    }
    [IO.File]::WriteAllText($kerstConfig, $text, $Utf8NoBom)
}

Write-Host ''
Write-Host 'Klaar! Herstart de server in txAdmin en verbind in FiveM met F8: connect localhost' -ForegroundColor Cyan
Write-Host 'Maak jezelf admin in txAdmin (Players > jouw naam > Set group admin) voor de /kerst commands.'
