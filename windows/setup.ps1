<#
.SYNOPSIS
    Rebuilds this Windows 11 machine: Dev Drive, apps, debloat, privacy, performance, dev environment,
    auto-maintenance, drivers, then a health check.

.EXAMPLE
    .\setup.ps1                         # everything (asks for admin once)
    .\setup.ps1 -Only debloat,privacy   # just some steps
    .\setup.ps1 -Skip apps,devdrive     # everything except these
    .\setup.ps1 -KeepFastStartup        # don't turn off Fast Startup
    .\setup.ps1 -Only verify            # read-only health check
#>
[CmdletBinding()]
param(
    [ValidateSet('devdrive','apps','debloat','privacy','performance','dev','maintenance','drivers','verify')]
    [string[]]$Only,
    [ValidateSet('devdrive','apps','debloat','privacy','performance','dev','maintenance','drivers','verify')]
    [string[]]$Skip,
    [switch]$KeepFastStartup,
    [switch]$NoExit
)

. "$PSScriptRoot\scripts\common.ps1"

# Re-launch elevated (same user account) so service, HKLM, Dev Drive and task changes work.
if (-not (Test-Admin)) {
    Write-Host 'Requesting administrator rights...' -ForegroundColor Yellow
    $cmd = "& '$PSCommandPath'"
    if ($Only) { $cmd += " -Only $($Only -join ',')" }
    if ($Skip) { $cmd += " -Skip $($Skip -join ',')" }
    if ($KeepFastStartup) { $cmd += ' -KeepFastStartup' }
    Start-Process powershell.exe -Verb RunAs -ArgumentList '-NoProfile','-ExecutionPolicy','Bypass','-NoExit','-Command', $cmd
    return
}

$steps = [ordered]@{
    devdrive    = { & "$PSScriptRoot\scripts\07-devdrive.ps1" }        # first, so toolchains install onto it
    apps        = { & "$PSScriptRoot\scripts\01-apps.ps1" }
    debloat     = { & "$PSScriptRoot\scripts\02-debloat.ps1" }
    privacy     = { & "$PSScriptRoot\scripts\03-privacy.ps1" }
    performance = { & "$PSScriptRoot\scripts\04-performance.ps1" -KeepFastStartup:$KeepFastStartup }
    dev         = { & "$PSScriptRoot\scripts\05-dev.ps1" }
    maintenance = { & "$PSScriptRoot\scripts\08-maintenance.ps1" }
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
Write-Host 'Restart Windows to apply everything (Fast Startup, GPU scheduling, Start menu, WSL cap).' -ForegroundColor Green
