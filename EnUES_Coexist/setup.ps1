[CmdletBinding()]
$ErrorActionPreference = 'Stop'

$p = New-Object Security.Principal.WindowsPrincipal([Security.Principal.WindowsIdentity]::GetCurrent())
if (-not $p.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) { Write-Warning 'Run as administrator.'; exit 1 }

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$Ps1 = Join-Path $ScriptDir 'EnUES_Coexist.ps1'
if (-not (Test-Path $Ps1)) { Write-Warning 'EnUES_Coexist.ps1 not found.'; exit 1 }

# Task 1: silent launch (on-demand)
$launchTask = 'EnUES_Launch'
$launchArg = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$Ps1`""
$launchAction = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument $launchArg
$launchPrincipal = New-ScheduledTaskPrincipal -UserId "$env:USERDOMAIN\$env:USERNAME" -RunLevel Highest -LogonType Interactive
Register-ScheduledTask -TaskName $launchTask -Action $launchAction -Principal $launchPrincipal -Force | Out-Null
Write-Host "Task registered: $launchTask"

# Task 2: login cleanup with delay + robust retry in script
$cleanTask = 'EnUES_Hibernate_Default'
$cleanArg = "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -Command `"Start-Sleep -Seconds 60; & '$Ps1' -Cleanup`""
$cleanAction = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument $cleanArg
$cleanTrigger = New-ScheduledTaskTrigger -AtLogOn
$cleanPrincipal = New-ScheduledTaskPrincipal -UserId "$env:USERDOMAIN\$env:USERNAME" -RunLevel Highest -LogonType Interactive
$cleanSettings = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable
Register-ScheduledTask -TaskName $cleanTask -Action $cleanAction -Trigger $cleanTrigger -Principal $cleanPrincipal -Settings $cleanSettings -Force | Out-Null
Write-Host "Task registered: $cleanTask (60s delay in task action)"

# Desktop shortcut (silent trigger)
$Desktop = [Environment]::GetFolderPath('Desktop')
$lnkPath = Join-Path $Desktop 'EnUES-with-hibernate.lnk'
$ws = New-Object -ComObject WScript.Shell
$sc = $ws.CreateShortcut($lnkPath)
$sc.TargetPath = 'C:\Windows\System32\WindowsPowerShell\v1.0\powershell.exe'
$sc.Arguments = '-NoProfile -WindowStyle Hidden -Command "schtasks /run /tn EnUES_Launch"'
$sc.WorkingDirectory = $ScriptDir
if (Test-Path 'F:\EnUES\EnUES.exe') { $sc.IconLocation = 'F:\EnUES\EnUES.exe,0' }
$sc.Description = 'Silently start EnUES; auto restore hibernation on exit'
$sc.WindowStyle = 7
$sc.Save()
Write-Host "Shortcut created: $lnkPath"
Write-Host 'Setup complete.'