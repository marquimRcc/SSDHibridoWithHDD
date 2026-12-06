$ErrorActionPreference = 'Stop'

$monitor = Join-Path $PSScriptRoot 'monitor-z-tier.ps1'
if (-not (Test-Path -LiteralPath $monitor)) {
    throw 'monitor-z-tier.ps1 não foi encontrado na mesma pasta.'
}

$taskName = 'Z-Tier-Realtime-Monitor'
$arguments = '-NoProfile -ExecutionPolicy Bypass -File "{0}"' -f $monitor
$action = New-ScheduledTaskAction -Execute 'PowerShell.exe' -Argument $arguments
$trigger = New-ScheduledTaskTrigger -AtLogOn
$settings = New-ScheduledTaskSettingsSet -StartWhenAvailable -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries
$principal = New-ScheduledTaskPrincipal -UserId "$env:USERDOMAIN\$env:USERNAME" -LogonType Interactive -RunLevel Highest

Register-ScheduledTask -TaskName $taskName -Action $action -Trigger $trigger -Settings $settings -Principal $principal -Force
Write-Host ('Tarefa criada: ' + $taskName) -ForegroundColor Green