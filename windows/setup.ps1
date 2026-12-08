<#
.SYNOPSIS
    Rebuilds this Windows 11 machine: apps, debloat, privacy, performance, dev environment, drivers.

.EXAMPLE
    .\setup.ps1                         # everything (asks for admin once)
    .\setup.ps1 -Only debloat,privacy   # just some steps
    .\setup.ps1 -Skip apps              # everything except installing apps
    .\setup.ps1 -DisableFastStartup     # also turn off Fast Startup
    .\setup.ps1 -Only verify            # read-only health check
#>
[CmdletBinding()]
param(
    [ValidateSet('apps','debloat','privacy','performance','dev','drivers','verify')]
    [string[]]$Only,
    [ValidateSet('apps','debloat','privacy','performance','dev','drivers','verify')]
    [string[]]$Skip,
    [switch]$DisableFastStartup
)

. "$PSScriptRoot\scripts\common.ps1"

# Re-launch elevated (same user account) so service, HKLM and Copilot changes work.
if (-not (Test-Admin)) {
    Write-Host 'Requesting administrator rights...' -ForegroundColor Yellow
    $argList = @('-NoProfile','-ExecutionPolicy','Bypass','-NoExit','-File', "`"$PSCommandPath`"")
    if ($Only) { $argList += @('-Only', ($Only -join ',')) }
    if ($Skip) { $argList += @('-Skip', ($Skip -join ',')) }
    if ($DisableFastStartup) { $argList += '-DisableFastStartup' }
    Start-Process powershell.exe -Verb RunAs -ArgumentList $argList
    return
}

$steps = [ordered]@{
    apps        = { & "$PSScriptRoot\scripts\01-apps.ps1" }
    debloat     = { & "$PSScriptRoot\scripts\02-debloat.ps1" }
    privacy     = { & "$PSScriptRoot\scripts\03-privacy.ps1" }
    performance = { & "$PSScriptRoot\scripts\04-performance.ps1" -DisableFastStartup:$DisableFastStartup }
    dev         = { & "$PSScriptRoot\scripts\05-dev.ps1" }
    drivers     = { & "$PSScriptRoot\scripts\06-drivers.ps1" }
    verify      = { & "$PSScriptRoot\scripts\verify.ps1" }
}

$log = Join-Path $PSScriptRoot ("logs\setup-{0:yyyyMMdd-HHmmss}.log" -f (Get-Date))
New-Item -ItemType Directory -Force (Split-Path $log) | Out-Null
Start-Transcript -Path $log | Out-Null

foreach ($name in $steps.Keys) {
    if ($Only -and $name -notin $Only) { continue }
    if ($Skip -and $name -in $Skip)    { continue }
    try { & $steps[$name] } catch { Write-Fail "$name step crashed: $($_.Exception.Message)" }
}

Stop-Transcript | Out-Null
Write-Host "`nDone. Log: $log" -ForegroundColor Green
Write-Host 'Restart Windows to apply everything (HAGS, Start menu, WSL cap).' -ForegroundColor Green
