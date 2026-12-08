# Developer environment: WSL/Docker memory cap, Claude Code MCP servers, git basics.
. "$PSScriptRoot\common.ps1"

Write-Step 'WSL / Docker memory cap'
$dst = Join-Path $env:USERPROFILE '.wslconfig'
if ((Test-Path $dst) -and ((Get-FileHash $dst).Hash -ne (Get-FileHash "$Global:RepoRoot\config\wslconfig").Hash)) {
    Copy-Item $dst "$dst.bak" -Force; Write-Warn2 "Existing .wslconfig backed up to $dst.bak"
}
Copy-Item "$Global:RepoRoot\config\wslconfig" $dst -Force
Write-Ok "$dst (6 GB cap; applies after 'wsl --shutdown' or reboot)"

Write-Step 'Claude Code MCP servers'
Update-SessionPath
if (Get-Command claude -ErrorAction SilentlyContinue) {
    $existing = (claude mcp list 2>$null) -join "`n"
    if ($existing -match 'nvidia-app') { Write-Skip 'nvidia-app (already configured)' }
    else {
        claude mcp add --transport http --scope user nvidia-app http://127.0.0.1:13508/mcp | Out-Null
        Write-Ok 'nvidia-app -> http://127.0.0.1:13508/mcp (user scope)'
    }
} else { Write-Warn2 'claude not on PATH; open a new terminal and re-run: .\setup.ps1 -Only dev' }

Write-Step 'Git'
if (Get-Command git -ErrorAction SilentlyContinue) {
    git config --global init.defaultBranch main
    git config --global core.autocrlf true
    git config --global pull.rebase false
    Write-Ok 'git defaults (main branch, autocrlf, merge on pull)'
    if (-not (git config --global user.name)) {
        Write-Warn2 'git identity not set. Run: git config --global user.name "Your Name"; git config --global user.email "you@example.com"'
    }
} else { Write-Warn2 'git not on PATH yet' }
