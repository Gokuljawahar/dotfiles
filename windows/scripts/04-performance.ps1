# Startup apps, background services/apps, Storage Sense, graphics, driver lock, Defender, Fast Startup.
param([switch]$KeepFastStartup)
. "$PSScriptRoot\common.ps1"
$cfg      = Read-JsonConfig 'config\bloatware.json'
$settings = Read-JsonConfig 'config\settings.json'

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

$transp = [bool]$settings.display.transparency
Set-RegDword 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' 'EnableTransparency' ([int]$transp)
Write-Ok "Transparency effects $(if ($transp) {'on'} else {'off'})"

Write-Step 'Background apps'
$bg = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\BackgroundAccessApplications'
foreach ($name in $settings.backgroundAppsDisable) {
    $pkg = Get-AppxPackage -Name $name -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $pkg) { Write-Skip "$name (not installed)"; continue }
    $k = Join-Path $bg $pkg.PackageFamilyName
    Set-RegDword $k 'Disabled' 1
    Set-RegDword $k 'DisabledByUser' 1
    Write-Ok "Background off: $name"
}

Write-Step 'Driver updates (prevent Windows Update overwriting GPU drivers)'
if (Test-Admin) {
    # Settings > System > About > Device installation settings = "No"
    Set-RegDword 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\DriverSearching' 'SearchOrderConfig' 0
    Set-RegDword 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Device Metadata' 'PreventDeviceMetadataFromNetwork' 1
    # Group-policy equivalent (honoured on Pro; harmless on Home)
    Set-RegDword 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\WindowsUpdate' 'ExcludeWUDriversInQualityUpdate' 1
    Write-Ok 'Windows Update will not replace drivers. Update GPU via NVIDIA app / AMD Adrenalin, chipset via MyASUS.'
} else { Write-Warn2 'Driver lock needs admin' }

Write-Step 'Delivery Optimization (no P2P update uploads)'
if (Test-Admin) {
    Set-RegDword 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization' 'DODownloadMode' 0
    Set-RegDword 'Registry::HKEY_USERS\S-1-5-20\Software\Microsoft\Windows\CurrentVersion\DeliveryOptimization\Settings' 'DownloadMode' 0
    Write-Ok 'Updates download from Microsoft only; no uploading to other PCs'
} else { Write-Warn2 'Delivery Optimization needs admin' }

Write-Step 'Microsoft Defender scan schedule'
if (Test-Admin) {
    try {
        $at = [DateTime]::Today.Add([TimeSpan]::Parse($settings.defenderScan.time))
        Set-MpPreference -ScanScheduleDay 0 -ScanScheduleTime $at `
                         -ScanOnlyIfIdleEnabled ([bool]$settings.defenderScan.onlyIfIdle) -ErrorAction Stop
        Write-Ok "Daily scan at $($settings.defenderScan.time), only when idle"
    } catch { Write-Fail "Defender schedule: $($_.Exception.Message)" }
} else { Write-Warn2 'Defender schedule needs admin' }

Write-Step 'Fast Startup'
if ($KeepFastStartup) { Write-Skip 'Fast Startup left as is (-KeepFastStartup)' }
elseif (-not (Test-Admin)) { Write-Warn2 'Fast Startup needs admin' }
elseif ($settings.fastStartup) {
    powercfg /hibernate on | Out-Null   # Fast Startup depends on the hibernation file
    Set-RegDword 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power' 'HiberbootEnabled' 1
    Write-Ok 'Fast Startup on (set "fastStartup": false in config/settings.json if dual-booting Linux)'
} else {
    Set-RegDword 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power' 'HiberbootEnabled' 0
    Write-Ok 'Fast Startup off (clean driver state each boot, safe dual-boot with Linux)'
}
