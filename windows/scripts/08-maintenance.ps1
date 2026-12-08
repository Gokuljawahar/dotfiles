# Registers a scheduled task that runs maintain.ps1 (debloat + privacy) 2 minutes after each sign-in,
# so apps that Windows feature updates reinstall are removed again automatically.
. "$PSScriptRoot\common.ps1"
Write-Step 'Auto-debloat at sign-in'
if (-not (Test-Admin)) { Write-Warn2 'Registering the task needs admin; run via setup.ps1'; return }

$script    = Join-Path $PSScriptRoot 'maintain.ps1'
$user      = [Security.Principal.WindowsIdentity]::GetCurrent().Name
$action    = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$script`""
$trigger   = New-ScheduledTaskTrigger -AtLogOn -User $user
$trigger.Delay = 'PT2M'
$principal = New-ScheduledTaskPrincipal -UserId $user -LogonType Interactive -RunLevel Highest
$settings  = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -ExecutionTimeLimit (New-TimeSpan -Minutes 15)
Register-ScheduledTask -TaskName 'Maintain' -TaskPath '\dotfiles\' -Action $action -Trigger $trigger `
    -Principal $principal -Settings $settings -Force | Out-Null
Write-Ok "Task \dotfiles\Maintain runs $script at sign-in (+2 min). Log: %LOCALAPPDATA%\dotfiles\maintain.log"
Write-Host '  If you move this repo, re-run: .\setup.ps1 -Only maintenance'
