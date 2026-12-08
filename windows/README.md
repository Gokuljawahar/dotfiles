# Windows 11 setup

One script to rebuild my Windows 11 laptop (ASUS TUF A15 FA506NCG): dev tools, debloat, privacy, performance tweaks, and a health check.

## Quick start (fresh Windows)

```powershell
# 1. Allow local scripts for this session
Set-ExecutionPolicy -Scope Process Bypass -Force

# 2. Get the repo (winget ships with Windows 11)
winget install --id Git.Git -e --source winget
git clone https://github.com/Gokuljawahar/dotfiles.git $HOME\dotfiles
cd $HOME\dotfiles\windows

# 3. Run everything (asks for admin once)
.\setup.ps1

# 4. Install GPU drivers if step 'drivers' opened the vendor pages, then restart
.\setup.ps1 -Only verify
```

## What each step does

| Step | Script | What it does |
|---|---|---|
| `apps` | `scripts/01-apps.ps1` | Installs everything in `config/apps.json` via winget, Node (nvm), Rust, Claude Code |
| `debloat` | `scripts/02-debloat.ps1` | Removes the apps in `config/bloatware.json` (News, Weather, Copilot, Widgets, Clipchamp…) |
| `privacy` | `scripts/03-privacy.ps1` | Start menu ads/suggestions, Bing in search, advertising ID, feedback prompts: off |
| `performance` | `scripts/04-performance.ps1` | Disables Docker/Edge/Teams at startup, ASUS diagnostic services to Manual, Storage Sense, Game Mode, GPU scheduling. `-DisableFastStartup` optional |
| `dev` | `scripts/05-dev.ps1` | `.wslconfig` (6 GB cap for WSL/Docker), Claude Code MCP servers, git defaults |
| `drivers` | `scripts/06-drivers.ps1` | Checks AMD/NVIDIA driver versions, opens the official download page if outdated |
| `verify` | `scripts/verify.ps1` | Read-only: confirms everything above + checks for freezes / GPU resets in the last 7 days |

```powershell
.\setup.ps1 -Only debloat,privacy     # pick steps
.\setup.ps1 -Skip apps                # everything except installs
.\setup.ps1 -DisableFastStartup       # also turn off Fast Startup (recommended when dual-booting Linux)
```

Every step is safe to re-run: it skips what is already done.

## Customising
- **Add/remove an app:** edit `config/apps.json` (find IDs with `winget search <name>`), or set `"enabled": false`.
- **Keep an app the debloat removes:** delete it from `config/bloatware.json`.
- **Change WSL memory:** edit `config/wslconfig`.

## Not automated (do by hand)
- **GPU drivers:** AMD Adrenalin (amd.com → Auto-Detect and Install) and the NVIDIA app → Drivers. Not on winget.
- **ASUS software:** MyASUS / Armoury Crate from the Microsoft Store or ASUS support.
- **Sign-ins:** GitHub (`gh auth login`), Google Cloud (`gcloud init`), Docker, Teams, OneDrive.
- **git identity:** `git config --global user.name "…"` and `user.email`.

## Docs
- [`docs/RCA-2026-12-teams-freeze.md`](docs/RCA-2026-12-teams-freeze.md): why Windows froze when opening Teams, and the fix
- [`docs/hardware.md`](docs/hardware.md): specs, RAM upgrade buying guide, ASUS settings
