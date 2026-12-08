# Graphics drivers. AMD Adrenalin and the NVIDIA app are not on winget, so this checks the
# installed versions and opens the official download pages when they are older than the minimum.
. "$PSScriptRoot\common.ps1"
Write-Step 'Graphics drivers'

# Minimums known good on this laptop (ASUS TUF A15 FA506NCG), Dec 2026.
$min = @{
    'AMD Radeon 780M'  = @{ Version = [version]'32.0.32029.2010'; Url = 'https://www.amd.com/en/support/download/drivers.html'; How = 'Auto-Detect and Install -> Full Install' }
    'NVIDIA GeForce'   = @{ Version = [version]'32.0.16.2147';    Url = 'https://www.nvidia.com/en-in/software/nvidia-app/';    How = 'NVIDIA app -> Drivers -> Download -> Express install' }
}

foreach ($gpu in Get-CimInstance Win32_VideoController) {
    $key = $min.Keys | Where-Object { $gpu.Name -like "$_*" } | Select-Object -First 1
    if (-not $key) { continue }
    $have = [version]$gpu.DriverVersion
    if ($have -ge $min[$key].Version) { Write-Ok "$($gpu.Name) $have" }
    else {
        Write-Warn2 "$($gpu.Name) $have is older than $($min[$key].Version). $($min[$key].How)"
        Start-Process $min[$key].Url
    }
}
Write-Host '  Chipset: ASUS support page for FA506NCG (or MyASUS) if Windows Update fails to install AMD chipset drivers.'
