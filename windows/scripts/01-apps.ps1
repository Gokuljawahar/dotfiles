# Installs every enabled app in config/apps.json with winget, then the language runtimes.
. "$PSScriptRoot\common.ps1"
Write-Step 'Installing apps (winget)'

if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
    Write-Fail 'winget not found. Install "App Installer" from the Microsoft Store, then re-run.'
    return
}

$cfg = Read-JsonConfig 'config\apps.json'
$installed = (winget list --accept-source-agreements --disable-interactivity 2>$null) -join "`n"

foreach ($app in $cfg.apps) {
    $label = if ($app.name) { "$($app.name) ($($app.id))" } else { $app.id }
    if (-not $app.enabled) { Write-Skip "$label (disabled in config)"; continue }
    if ($installed -match [regex]::Escape($app.id)) { Write-Skip "$label (already installed)"; continue }

    $wgArgs = @('install', '--id', $app.id, '--exact', '--silent',
                '--accept-package-agreements', '--accept-source-agreements', '--disable-interactivity')
    if ($app.source) { $wgArgs += @('--source', $app.source) } else { $wgArgs += @('--source', 'winget') }
    if ($app.scope)  { $wgArgs += @('--scope', $app.scope) }

    & winget @wgArgs | Out-Null
    if ($LASTEXITCODE -eq 0) { Write-Ok $label } else { Write-Fail "$label (winget exit $LASTEXITCODE)" }
}

Update-SessionPath

Write-Step 'Language runtimes'
if (Get-Command nvm -ErrorAction SilentlyContinue) {
    nvm install $cfg.runtimes.node | Out-Null; nvm use $cfg.runtimes.node | Out-Null
    Write-Ok "Node $($cfg.runtimes.node) via nvm"
} else { Write-Warn2 ("nvm not on PATH yet. Open a new terminal and run: nvm install " + $cfg.runtimes.node) }

if (Get-Command rustup -ErrorAction SilentlyContinue) {
    rustup default $cfg.runtimes.rust | Out-Null; Write-Ok "Rust $($cfg.runtimes.rust)"
} else { Write-Warn2 'rustup not on PATH yet. Open a new terminal and run: rustup default stable' }

Write-Step 'Claude Code'
if (Get-Command claude -ErrorAction SilentlyContinue) { Write-Skip 'Claude Code (already installed)' }
else {
    try { Invoke-RestMethod https://claude.ai/install.ps1 | Invoke-Expression; Write-Ok 'Claude Code' }
    catch { Write-Fail "Claude Code: $($_.Exception.Message)" }
}
