# Lokale FiveM-server (FXServer + txAdmin) downloaden en starten
param([string]$InstallDir = 'C:\FXServer')

$ErrorActionPreference = 'Stop'
$ProgressPreference = 'SilentlyContinue'
[Net.ServicePointManager]::SecurityProtocol = [Net.SecurityProtocolType]::Tls12

$ServerDir = Join-Path $InstallDir 'server'
$Fx = Join-Path $ServerDir 'FXServer.exe'

function Test-Port([int]$Port) {
    $client = New-Object Net.Sockets.TcpClient
    try {
        $task = $client.ConnectAsync('127.0.0.1', $Port)
        return $task.Wait(1000) -and $client.Connected
    } catch { return $false } finally { $client.Close() }
}

Write-Host ''
Write-Host '=== Lokale FiveM ESX server ===' -ForegroundColor Cyan
Write-Host "Installatiemap: $InstallDir"
Write-Host ''

# 1. FXServer downloaden
if (-not (Test-Path $Fx)) {
    Write-Host 'Nieuwste aanbevolen FXServer-versie opzoeken...'
    $info = Invoke-RestMethod 'https://changelogs-live.fivem.net/api/changelog/versions/win32/server'
    $url = $info.recommended_download
    Write-Host "Versie $($info.recommended) downloaden..."

    New-Item -ItemType Directory -Force -Path $ServerDir | Out-Null
    $archive = Join-Path $InstallDir 'server.7z'
    Invoke-WebRequest -Uri $url -OutFile $archive -UseBasicParsing

    Write-Host 'Uitpakken...'
    $sevenZip = @("$env:ProgramFiles\7-Zip\7z.exe", "${env:ProgramFiles(x86)}\7-Zip\7z.exe") |
        Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1

    if ($sevenZip) {
        & $sevenZip x $archive "-o$ServerDir" -y | Out-Null
    } else {
        # Windows 11 kan .7z uitpakken met tar
        & tar.exe -xf $archive -C $ServerDir 2>$null
    }

    if (-not (Test-Path $Fx)) {
        Write-Host ''
        Write-Host 'Uitpakken is mislukt. Installeer 7-Zip en start dit script opnieuw:' -ForegroundColor Red
        Write-Host '  winget install -e --id 7zip.7zip'
        Write-Host '  (of download het van https://www.7-zip.org)'
        exit 1
    }
    Remove-Item $archive -Force
    Write-Host 'FXServer is geinstalleerd.' -ForegroundColor Green
} else {
    Write-Host 'FXServer is al geinstalleerd.' -ForegroundColor Green
}

# 2. Database controleren (ESX heeft MySQL/MariaDB nodig)
if (-not (Test-Port 3306)) {
    Write-Host ''
    Write-Host 'Er draait geen database op poort 3306. ESX heeft MariaDB of MySQL nodig.' -ForegroundColor Yellow
    $answer = Read-Host 'MariaDB nu installeren via winget? (J/N)'
    if ($answer -match '^[jJyY]') {
        Write-Host 'Kies tijdens de installatie een root-wachtwoord en ONTHOUD het (txAdmin vraagt erom).'
        winget install -e --id MariaDB.Server
    } else {
        Write-Host 'Zorg zelf voor een database (bijv. XAMPP) voordat je de ESX recipe installeert.'
    }
} else {
    Write-Host 'Database gevonden op poort 3306.' -ForegroundColor Green
}

# 3. Starten
Write-Host ''
Write-Host 'Server wordt gestart. txAdmin opent in je browser (http://localhost:40120).' -ForegroundColor Cyan
Write-Host 'Eerste keer? Volg LEESMIJ.txt: koppel je Cfx.re account en kies de recipe "ESX Legacy".'
Write-Host 'Sta de Windows Firewall-melding toe. Sluit dit venster om de server te stoppen.'
Write-Host ''

Set-Location $InstallDir
& $Fx
