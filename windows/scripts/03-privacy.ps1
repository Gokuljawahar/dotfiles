# Turns off Start menu ads/suggestions, Bing in search, ad tracking and feedback prompts.
. "$PSScriptRoot\common.ps1"
Write-Step 'Privacy: ads, suggestions, tracking'

$cdm = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager'
@(
  'SubscribedContent-338388Enabled','SubscribedContent-338389Enabled','SubscribedContent-338393Enabled',
  'SubscribedContent-353694Enabled','SubscribedContent-353696Enabled','SubscribedContent-310093Enabled',
  'SystemPaneSuggestionsEnabled','SilentInstalledAppsEnabled','SoftLandingEnabled',
  'RotatingLockScreenOverlayEnabled','PreInstalledAppsEnabled','OemPreInstalledAppsEnabled','ContentDeliveryAllowed'
) | ForEach-Object { Set-RegDword $cdm $_ 0 }
Write-Ok 'Start menu / lock screen suggestions and silent app installs off'

$adv = 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Explorer\Advanced'
Set-RegDword $adv 'Start_IrisRecommendations' 0
Set-RegDword $adv 'ShowSyncProviderNotifications' 0
# Widgets button: Windows protects this value on some builds; the Widgets app is removed anyway.
try { Set-ItemProperty $adv 'TaskbarDa' 0 -Type DWord -ErrorAction Stop } catch { }
Set-RegDword 'HKCU:\Software\Microsoft\Windows\CurrentVersion\UserProfileEngagement' 'ScoobeSystemSettingEnabled' 0
Write-Ok 'Start recommendations, Explorer ads, "finish setting up" nags off'

Set-RegDword 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Search' 'BingSearchEnabled' 0
Write-Ok 'Bing web results in Start search off'

Set-RegDword 'HKCU:\Software\Policies\Microsoft\Windows\WindowsCopilot' 'TurnOffWindowsCopilot' 1
Set-RegDword 'HKCU:\Software\Policies\Microsoft\Windows\Explorer' 'DisableSearchBoxSuggestions' 1
Write-Ok 'Copilot turned off by user policy; web suggestions in search box off'

# Microsoft Store: no auto-installed "suggested" apps, no promotional app installs
Set-RegDword 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' 'SubscribedContent-314559Enabled' 0
Set-RegDword 'HKCU:\Software\Microsoft\Windows\CurrentVersion\ContentDeliveryManager' 'SubscribedContent-280815Enabled' 0
if (Test-Admin) {
    Set-RegDword 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent' 'DisableWindowsConsumerFeatures' 1
    Set-RegDword 'HKLM:\SOFTWARE\Policies\Microsoft\Windows\CloudContent' 'DisableConsumerAccountStateContent' 1
}
Write-Ok 'Store / consumer "suggested app" installs off'

# Edge: no startup boost, no running in the background after closing
foreach ($root in 'HKLM:\SOFTWARE\Policies\Microsoft\Edge','HKCU:\Software\Policies\Microsoft\Edge') {
    if ($root -like 'HKLM*' -and -not (Test-Admin)) { continue }
    try { Set-RegDword $root 'StartupBoostEnabled' 0; Set-RegDword $root 'BackgroundModeEnabled' 0 } catch { }
}
Write-Ok 'Edge startup boost and background mode off'

Set-RegDword 'HKCU:\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo' 'Enabled' 0
Set-RegDword 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Privacy' 'TailoredExperiencesWithDiagnosticDataEnabled' 0
Set-RegDword 'HKCU:\Software\Microsoft\Input\TIPC' 'Enabled' 0
Set-RegDword 'HKCU:\Software\Microsoft\Siuf\Rules' 'NumberOfSIUFInPeriod' 0
Write-Ok 'Advertising ID, tailored experiences, typing data, feedback prompts off'
