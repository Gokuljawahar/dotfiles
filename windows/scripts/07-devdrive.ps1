# Creates a Dev Drive (ReFS, Defender performance mode) on an expandable VHDX, mounts it at every boot,
# and points package caches at it: npm, pip, NuGet, Cargo. Put your code in <letter>:\code.
. "$PSScriptRoot\common.ps1"
$dd = (Read-JsonConfig 'config\settings.json').devDrive
Write-Step "Dev Drive ($($dd.letter):)"

if (-not $dd.enabled) { Write-Skip 'Disabled in config/settings.json'; return }
if (-not (Test-Admin)) { Write-Warn2 'Dev Drive needs admin; run via setup.ps1'; return }
$L = $dd.letter

# 1. Create / attach the VHDX
$vol = Get-Volume -DriveLetter $L -ErrorAction SilentlyContinue
if ($vol -and $vol.FileSystemLabel -ne $dd.label) { Write-Fail "${L}: is already used by '$($vol.FileSystemLabel)'. Change devDrive.letter in config."; return }

if (-not $vol) {
    New-Item -ItemType Directory -Force (Split-Path $dd.vhdPath) | Out-Null
    if (-not (Test-Path $dd.vhdPath)) {
        $dp = Join-Path $env:TEMP 'devdrive-diskpart.txt'
        "create vdisk file=`"$($dd.vhdPath)`" maximum=$($dd.sizeGB * 1024) type=expandable" | Set-Content $dp -Encoding ASCII
        diskpart /s $dp | Out-Null; Remove-Item $dp
        if (-not (Test-Path $dd.vhdPath)) { Write-Fail 'diskpart could not create the VHDX'; return }
        $disk = Mount-DiskImage -ImagePath $dd.vhdPath -PassThru | Get-Disk
        Initialize-Disk -Number $disk.Number -PartitionStyle GPT
        New-Partition -DiskNumber $disk.Number -UseMaximumSize -DriveLetter $L | Out-Null
        Format-Volume -DriveLetter $L -DevDrive -FileSystem ReFS -NewFileSystemLabel $dd.label -Confirm:$false | Out-Null
        Write-Ok "Created $($dd.sizeGB) GB expandable Dev Drive at $($dd.vhdPath)"
    } else {
        $img = Get-DiskImage -ImagePath $dd.vhdPath
        if (-not $img.Attached) { Mount-DiskImage -ImagePath $dd.vhdPath | Out-Null }
        $part = Get-DiskImage -ImagePath $dd.vhdPath | Get-Disk | Get-Partition | Where-Object Type -eq 'Basic'
        if ($part.DriveLetter -ne $L) { $part | Set-Partition -NewDriveLetter $L }
        Write-Ok "Attached existing $($dd.vhdPath)"
    }
} else { Write-Skip "${L}: Dev Drive already mounted" }

fsutil devdrv trust "${L}:" | Out-Null
Write-Ok 'Dev Drive trusted (Defender performance mode)'

# 2. Re-attach at every boot (VHDX files are not mounted automatically)
$mountScript = Join-Path (Split-Path $dd.vhdPath) 'mount-devdrive.ps1'
$mountLog    = Join-Path (Split-Path $dd.vhdPath) 'mount-devdrive.log'
@"
# Re-attaches the Dev Drive. Retries because storage services may not be ready right after boot.
`$vhd = '$($dd.vhdPath)'; `$letter = '$L'
for (`$i = 1; `$i -le 12; `$i++) {
    try {
        `$img = Get-DiskImage -ImagePath `$vhd -ErrorAction Stop
        if (-not `$img.Attached) { Mount-DiskImage -ImagePath `$vhd -ErrorAction Stop | Out-Null }
        `$p = Get-DiskImage -ImagePath `$vhd | Get-Disk | Get-Partition | Where-Object Type -eq 'Basic'
        if (`$p.DriveLetter -ne `$letter) { `$p | Set-Partition -NewDriveLetter `$letter -ErrorAction Stop }
        "`$(Get-Date -Format s) mounted on attempt `$i" | Out-File '$mountLog' -Append; exit 0
    } catch { "`$(Get-Date -Format s) attempt `$i failed: `$(`$_.Exception.Message)" | Out-File '$mountLog' -Append; Start-Sleep 5 }
}
exit 1
"@ | Set-Content $mountScript -Encoding UTF8
$action    = New-ScheduledTaskAction -Execute 'powershell.exe' -Argument "-NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File `"$mountScript`""
$triggers  = @((New-ScheduledTaskTrigger -AtStartup), (New-ScheduledTaskTrigger -AtLogOn))   # logon = backup
$principal = New-ScheduledTaskPrincipal -UserId 'SYSTEM' -LogonType ServiceAccount -RunLevel Highest
# Defaults only run on AC power; a laptop booting on battery would never mount the drive.
$tset      = New-ScheduledTaskSettingsSet -AllowStartIfOnBatteries -DontStopIfGoingOnBatteries -StartWhenAvailable `
                 -ExecutionTimeLimit (New-TimeSpan -Minutes 5)
Register-ScheduledTask -TaskName 'DevDrive-Mount' -TaskPath '\dotfiles\' -Action $action -Trigger $triggers `
    -Principal $principal -Settings $tset -Force | Out-Null
Write-Ok "Scheduled task \dotfiles\DevDrive-Mount re-attaches it at boot and sign-in, on battery too (log: $mountLog)"

# 3. Folders, not indexed by Windows Search
foreach ($f in $dd.folders) { New-Item -ItemType Directory -Force "${L}:\$f" | Out-Null }
attrib +I "${L}:\" /D | Out-Null
Write-Ok "Folders: $($dd.folders -join ', ') (excluded from Search indexing)"

# 4. Package caches -> Dev Drive (user environment)
Update-SessionPath
[Environment]::SetEnvironmentVariable('npm_config_cache', "${L}:\packages\npm-cache", 'User')
[Environment]::SetEnvironmentVariable('PIP_CACHE_DIR',   "${L}:\packages\pip-cache", 'User')
[Environment]::SetEnvironmentVariable('NUGET_PACKAGES',  "${L}:\packages\nuget",     'User')
Write-Ok 'npm, pip, NuGet caches -> Dev Drive'

# Cargo: move CARGO_HOME (registry, git checkouts, rustup proxies) and fix PATH
$newCargo = "${L}:\packages\cargo"
$oldCargo = Join-Path $env:USERPROFILE '.cargo'
$curCargo = [Environment]::GetEnvironmentVariable('CARGO_HOME','User')
if ($curCargo -eq $newCargo) { Write-Skip 'CARGO_HOME already on Dev Drive' }
else {
    if (Test-Path $oldCargo) {
        robocopy $oldCargo $newCargo /E /NFL /NDL /NJH /NJS /NP | Out-Null
        if ($LASTEXITCODE -ge 8) { Write-Fail "Copying .cargo failed (robocopy $LASTEXITCODE); left as is"; return }
    }
    [Environment]::SetEnvironmentVariable('CARGO_HOME', $newCargo, 'User')
    $userPath = [Environment]::GetEnvironmentVariable('Path','User')
    $parts = $userPath -split ';' | Where-Object { $_ -and $_ -notlike '*\.cargo\bin' -and $_ -ne "$newCargo\bin" }
    [Environment]::SetEnvironmentVariable('Path', (@("$newCargo\bin") + $parts) -join ';', 'User')
    $env:CARGO_HOME = $newCargo; Update-SessionPath
    if ((Test-Path $oldCargo) -and (Test-Path "$newCargo\bin\cargo.exe")) {
        & "$newCargo\bin\cargo.exe" --version *> $null
        if ($LASTEXITCODE -eq 0) { Remove-Item $oldCargo -Recurse -Force; Write-Ok "CARGO_HOME -> $newCargo (old .cargo removed)" }
        else { Write-Warn2 "cargo did not run from $newCargo; old $oldCargo kept" }
    } else { Write-Ok "CARGO_HOME -> $newCargo" }
}
Write-Host "  Put your projects in ${L}:\code. Open a new terminal to pick up the new environment variables."
