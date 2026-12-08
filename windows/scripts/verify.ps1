# Read-only health check: confirms the configuration is applied and looks for freezes / GPU resets.
. "$PSScriptRoot\common.ps1"
$cfg  = Read-JsonConfig 'config\bloatware.json'
$pass = 0; $fail = 0
function Check($ok, $msg) { if ($ok) { Write-Ok $msg; $script:pass++ } else { Write-Fail $msg; $script:fail++ } }

Write-Step 'Hardware'
$os = Get-CimInstance Win32_OperatingSystem
$ram = @(Get-CimInstance Win32_PhysicalMemory)
Write-Host ("  RAM: {0} stick(s), {1} GB, {2} MT/s | in use {3:N1}/{4:N1} GB" -f $ram.Count,
    (($ram | Measure-Object Capacity -Sum).Sum/1GB), ($ram | Select-Object -First 1).ConfiguredClockSpeed,
    (($os.TotalVisibleMemorySize-$os.FreePhysicalMemory)/1MB), ($os.TotalVisibleMemorySize/1MB))
if ($ram.Count -lt 2) { Write-Warn2 'Single-channel RAM. Add a matching 16 GB DDR5-5600 SO-DIMM (see docs/hardware.md).' }
Get-CimInstance Win32_VideoController | ForEach-Object { Write-Host "  GPU: $($_.Name)  driver $($_.DriverVersion)" }

Write-Step 'Bloatware removed'
foreach ($n in $cfg.appx) { Check (-not (Get-AppxPackage -Name $n -ErrorAction SilentlyContinue)) $n }
Check (-not (Get-ItemProperty 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\Microsoft Copilot' -ErrorAction SilentlyContinue)) 'Copilot (desktop)'

Write-Step 'Startup & services'
$approved = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\StartupApproved\Run'
$props = Get-ItemProperty $approved -ErrorAction SilentlyContinue
foreach ($pattern in $cfg.startupDisable) {
    $names = (Get-Item 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Run' -ErrorAction SilentlyContinue).Property | Where-Object { $_ -like $pattern }
    foreach ($n in $names) { Check ($props.$n -and ($props.$n[0] -band 1)) "Startup disabled: $n" }
}
foreach ($s in $cfg.servicesManual) {
    $svc = Get-Service $s -ErrorAction SilentlyContinue
    if ($svc) { Check ($svc.StartType -eq 'Manual') "$s is Manual" }
}

Write-Step 'Settings'
$cdm = Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' -ErrorAction SilentlyContinue
Check ($cdm.SystemPaneSuggestionsEnabled -eq 0) 'Start menu suggestions off'
Check ((Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo' -ErrorAction SilentlyContinue).Enabled -eq 0) 'Advertising ID off'
Check ((Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Search' -ErrorAction SilentlyContinue).BingSearchEnabled -eq 0) 'Bing in Start search off'
Check ((Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\StorageSense\Parameters\StoragePolicy' -ErrorAction SilentlyContinue).'01' -eq 1) 'Storage Sense on'
Check (Test-Path "$env:USERPROFILE\.wslconfig") '.wslconfig present (WSL memory cap)'
$set = Read-JsonConfig 'config\settings.json'
$fs = (Get-ItemProperty 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Power' -ErrorAction SilentlyContinue).HiberbootEnabled
Check ([bool]$fs -eq [bool]$set.fastStartup) "Fast Startup $(if ($set.fastStartup) {'on'} else {'off'}) (as configured)"
Check ((Get-ItemProperty 'HKCU:\Software\Policies\Microsoft\Windows\WindowsCopilot' -ErrorAction SilentlyContinue).TurnOffWindowsCopilot -eq 1) 'Copilot off by policy'
Check ((Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\DriverSearching' -ErrorAction SilentlyContinue).SearchOrderConfig -eq 0) 'Windows Update driver installs off (GPU drivers protected)'
Check ((Get-ItemProperty 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\DeliveryOptimization' -ErrorAction SilentlyContinue).DODownloadMode -eq 0) 'Delivery Optimization P2P off'
$tr = (Get-ItemProperty 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Themes\Personalize' -ErrorAction SilentlyContinue).EnableTransparency
Check ([bool]$tr -eq [bool]$set.display.transparency) "Transparency $(if ($set.display.transparency) {'on'} else {'off'}) (as configured)"
$edge = Get-ItemProperty 'HKCU:\Software\Policies\Microsoft\Edge' -ErrorAction SilentlyContinue
Check ($edge.StartupBoostEnabled -eq 0 -and $edge.BackgroundModeEnabled -eq 0) 'Edge startup boost / background mode off'

Write-Step 'Dev Drive & maintenance'
if ($set.devDrive.enabled) {
    $v = Get-Volume -DriveLetter $set.devDrive.letter -ErrorAction SilentlyContinue
    Check ($v -and $v.FileSystem -eq 'ReFS') "Dev Drive $($set.devDrive.letter): mounted (ReFS)"
    Check ([Environment]::GetEnvironmentVariable('npm_config_cache','User') -like "$($set.devDrive.letter):*") 'npm cache on Dev Drive'
    $mt = Get-ScheduledTask -TaskPath '\dotfiles\' -TaskName 'DevDrive-Mount' -ErrorAction SilentlyContinue
    Check ($mt -and -not $mt.Settings.DisallowStartIfOnBatteries) 'Dev Drive auto-mount task (runs on battery too)'
}
Check (Get-ScheduledTask -TaskPath '\dotfiles\' -TaskName 'Maintain' -ErrorAction SilentlyContinue) 'Auto-debloat at sign-in task'

Write-Step 'Stability (last 7 days)'
$since = (Get-Date).AddDays(-7)
$hard  = Get-WinEvent -FilterHashtable @{LogName='System'; Id=41; StartTime=$since} -ErrorAction SilentlyContinue
$tdr   = Get-WinEvent -FilterHashtable @{LogName='System'; Id=4101; StartTime=$since} -ErrorAction SilentlyContinue
$hangs = Get-WinEvent -FilterHashtable @{LogName='Application'; Id=1002; StartTime=$since} -ErrorAction SilentlyContinue
Check (-not $hard)  "No unexpected shutdowns (Event 41)  [$(@($hard).Count)]"
Check (-not $tdr)   "No GPU driver resets (Event 4101)    [$(@($tdr).Count)]"
Check (-not $hangs) "No app hangs (Event 1002)            [$(@($hangs).Count)]"
$hard | ForEach-Object { Write-Host "    unexpected shutdown logged $($_.TimeCreated)" -ForegroundColor Yellow }

Write-Host "`nResult: $pass passed, $fail failed" -ForegroundColor $(if ($fail) {'Yellow'} else {'Green'})
