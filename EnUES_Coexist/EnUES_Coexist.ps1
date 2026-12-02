[CmdletBinding()]
param([switch]$Cleanup)
$ErrorActionPreference = 'Stop'

$DriverName = 'EnProtectDrv'
$EnUESExe   = 'F:\EnUES\EnUES.exe'
$WatchNames = @('EnUES','EnTrayIcon','enuesAssist','EnHelper')
$PollSeconds = 30

$principal = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
$isAdmin = $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
if (-not $isAdmin) { Write-Host 'Admin required.' -ForegroundColor Yellow; exit 1 }

function Enable-EnProtectDrv {
    sc.exe config $DriverName start= auto 2>$null | Out-Null
    sc.exe start $DriverName 2>$null | Out-Null
    Start-Sleep -Seconds 1
}
function Disable-EnProtectDrv {
    sc.exe stop $DriverName 2>$null | Out-Null
    Start-Sleep -Seconds 3
    sc.exe config $DriverName start= disabled 2>$null | Out-Null
}
function Get-HibernateEnabled {
    try { return ((Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Power' -ErrorAction Stop).HibernateEnabled -eq 1) }
    catch { return $false }
}
function Enable-Hibernate {
    # ?? powercfg /h on ????????????????????????
    for ($i = 1; $i -le 15; $i++) {
        powercfg /h on 2>$null
        Start-Sleep -Seconds 8
        if (Get-HibernateEnabled) { return $true }
        Start-Sleep -Seconds 22
    }
    return $false
}

if ($Cleanup) {
    Disable-EnProtectDrv
    Enable-Hibernate | Out-Null
    exit 0
}

if (-not (Test-Path $EnUESExe)) { Write-Warning "EnUES not found: $EnUESExe"; exit 1 }

Enable-EnProtectDrv
Start-Process $EnUESExe

do {
    Start-Sleep -Seconds $PollSeconds
    $running = Get-Process -Name $WatchNames -ErrorAction SilentlyContinue
} while ($running)

Disable-EnProtectDrv
Enable-Hibernate | Out-Null