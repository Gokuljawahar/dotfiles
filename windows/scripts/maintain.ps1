# Runs silently at every sign-in (scheduled by 08-maintenance.ps1): removes bloat that Windows
# feature updates reinstall and re-applies the privacy settings. Same config as the rest of the repo.
$log = Join-Path $env:LOCALAPPDATA 'dotfiles\maintain.log'
New-Item -ItemType Directory -Force (Split-Path $log) | Out-Null
if ((Test-Path $log) -and (Get-Item $log).Length -gt 1MB) { Remove-Item $log }
Start-Transcript -Path $log -Append | Out-Null
"--- $(Get-Date -Format s)"
& "$PSScriptRoot\02-debloat.ps1"
& "$PSScriptRoot\03-privacy.ps1"
Stop-Transcript | Out-Null
