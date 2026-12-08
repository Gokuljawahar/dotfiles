# Startup apps, background services, Storage Sense, graphics tweaks and (optionally) Fast Startup.
param([switch]$DisableFastStartup)
. "$PSScriptRoot\common.ps1"
$cfg = Read-JsonConfig 'config\bloatware.json'

Write-Step 'Startup apps'
$run      = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run'
$approved = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run'
if (-not (Test-Path $approved)) { New-Item $approved -Force | Out-Null }
$disabled = [byte[]](@(3,0,0,0) + [BitConverter]::GetBytes((Get-Date).ToFileTime()))
$entries  = (Get-Item $run -ErrorAction SilentlyContinue).Property
foreach ($pattern in $cfg.startupDisable) {
    $hits = $entries | Where-Object { $_ -like $pattern }
    if (-not $hits) { Write-Skip "$pattern (no startup entry yet; re-run after first launch)"; continue }
    foreach ($h in $hits) { Set-ItemProperty $approved $h $disabled -Type Binary; Write-Ok "Startup disabled: $h" }
}
# New Teams also registers an app startup task
$teamsTask = 'HKCU:\Software\Classes\Local Settings\Software\Microsoft\Windows\CurrentVersion\AppModel\SystemAppData\MSTeams_8wekyb3d8bbwe\TeamsTfwStartupTask'
if (Test-Path $teamsTask) { Set-RegDword $teamsTask 'State' 1; Write-Ok 'Teams startup task disabled' }
# Docker's own "start at login" setting
$dockerCfg = "$env:APPDATA\Docker\settings-store.json"
if (Test-Path $dockerCfg) {
    $j = Get-Content $dockerCfg -Raw | ConvertFrom-Json
    $j | Add-Member -NotePropertyName AutoStart -NotePropertyValue $false -Force
    $j | ConvertTo-Json -Depth 20 | Set-Content $dockerCfg -Encoding UTF8
    Write-Ok 'Docker AutoStart=false'
}

Write-Step 'Background services'
foreach ($svc in $cfg.servicesManual) {
    if (-not (Get-Service $svc -ErrorAction SilentlyContinue)) { Write-Skip "$svc (not present)"; continue }
    if (-not (Test-Admin)) { Write-Warn2 "$svc needs admin"; continue }
    Set-Service $svc -StartupType Manual; Stop-Service $svc -Force -ErrorAction SilentlyContinue
    Write-Ok "$svc -> Manual"
}

Write-Step 'Storage Sense'
$ss = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\StorageSense\Parameters\StoragePolicy'
Set-RegDword $ss '01' 1      # on
Set-RegDword $ss '2048' 7    # run weekly
Set-RegDword $ss '04' 1      # delete temp files
Set-RegDword $ss '08' 1      # clean recycle bin
Set-RegDword $ss '256' 30    # ...after 30 days
Write-Ok 'Storage Sense on (weekly, temp files, Recycle Bin after 30 days)'

Write-Step 'Graphics / gaming'
Set-RegDword 'HKCU:\Software\Microsoft\GameBar' 'AutoGameModeEnabled' 1
Write-Ok 'Game Mode on'
if (Test-Admin) {
    Set-RegDword 'HKLM:\SYSTEM\CurrentControlSet\Control\GraphicsDrivers' 'HwSchMode' 2
    Write-Ok 'Hardware-accelerated GPU scheduling on (after reboot)'
} else { Write-Warn2 'HAGS needs admin' }

if ($DisableFastStartup) {
    Write-Step 'Fast Startup'
    if (Test-Admin) {
        Set-RegDword 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power' 'HiberbootEnabled' 0
        Write-Ok 'Fast Startup off (clean driver state each boot, safe dual-boot with Linux)'
    } else { Write-Warn2 'Fast Startup needs admin' }
}
