# Removes preinstalled bloat listed in config/bloatware.json.
. "$PSScriptRoot\common.ps1"
$cfg = Read-JsonConfig 'config\bloatware.json'

Write-Step 'Removing Store bloatware'
foreach ($name in $cfg.appx) {
    $pkg = Get-AppxPackage -Name $name -ErrorAction SilentlyContinue
    if (-not $pkg) { Write-Skip "$name (not installed)"; continue }
    try { $pkg | Remove-AppxPackage -ErrorAction Stop; Write-Ok $name }
    catch { Write-Fail "${name}: $($_.Exception.Message.Split("`n")[0])" }
    # Stop it coming back for new user profiles
    if (Test-Admin) {
        Get-AppxProvisionedPackage -Online -ErrorAction SilentlyContinue |
            Where-Object DisplayName -eq $name |
            Remove-AppxProvisionedPackage -Online -ErrorAction SilentlyContinue | Out-Null
    }
}

Write-Step 'Removing desktop bloatware'
foreach ($item in $cfg.win32) {
    if ($item.name -eq 'Copilot') {
        $key = 'HKLM:\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\Microsoft Copilot'
        $reg = Get-ItemProperty $key -ErrorAction SilentlyContinue
        if (-not $reg) { Write-Skip 'Copilot (not installed)'; continue }
        if (-not (Test-Admin)) { Write-Warn2 'Copilot needs admin; re-run setup.ps1 as admin'; continue }
        $exe = ($reg.UninstallString -split '"')[1]
        Get-Process -Name 'Copilot*','mscopilot*' -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
        Start-Process $exe -ArgumentList '--uninstall','--mscopilot','--channel=stable','--system-level','--force-uninstall' -Wait
        if (Get-ItemProperty $key -ErrorAction SilentlyContinue) { Write-Fail 'Copilot still installed' } else { Write-Ok 'Copilot' }
    }
    elseif ($item.nvidiaPackage) {
        $nvi = 'C:\Program Files\NVIDIA Corporation\Installer2\InstallerCore\NVI2.DLL'
        $present = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall\*' -ErrorAction SilentlyContinue |
                   Where-Object { $_.PSChildName -like "*_$($item.nvidiaPackage)" }
        if (-not $present -or -not (Test-Path $nvi)) { Write-Skip "$($item.name) (not installed)"; continue }
        if (-not (Test-Admin)) { Write-Warn2 "$($item.name) needs admin"; continue }
        Start-Process "$env:WINDIR\SysWOW64\RunDll32.EXE" -ArgumentList "`"$nvi`",UninstallPackage $($item.nvidiaPackage) -silent" -Wait
        Write-Ok $item.name
    }
}
