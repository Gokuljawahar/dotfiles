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
Set-RegDword $adv 'TaskbarDa' 0 2>$null   # Widgets button (may be protected; app is removed anyway)
Set-RegDword 'HKCU:\Software\Microsoft\Windows\CurrentVersion\UserProfileEngagement' 'ScoobeSystemSettingEnabled' 0
Write-Ok 'Start recommendations, Explorer ads, "finish setting up" nags off'

Set-RegDword 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Search' 'BingSearchEnabled' 0
Write-Ok 'Bing web results in Start search off'

Set-RegDword 'HKCU:\Software\Microsoft\Windows\CurrentVersion\AdvertisingInfo' 'Enabled' 0
Set-RegDword 'HKCU:\Software\Microsoft\Windows\CurrentVersion\Privacy' 'TailoredExperiencesWithDiagnosticDataEnabled' 0
Set-RegDword 'HKCU:\Software\Microsoft\Input\TIPC' 'Enabled' 0
Set-RegDword 'HKCU:\Software\Microsoft\Siuf\Rules' 'NumberOfSIUFInPeriod' 0
Write-Ok 'Advertising ID, tailored experiences, typing data, feedback prompts off'
