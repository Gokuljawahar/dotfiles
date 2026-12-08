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

Steps run in this order:

| Step | Script | What it does |
|---|---|---|
| `devdrive` | `scripts/07-devdrive.ps1` | 100 GB expandable **Dev Drive** (ReFS, Defender performance mode) at `D:`, auto-mounted at boot; npm/pip/NuGet/Cargo caches moved onto it; put code in `D:\code` |
| `apps` | `scripts/01-apps.ps1` | Installs everything in `config/apps.json` via winget, Node (nvm), Rust, Claude Code |
| `debloat` | `scripts/02-debloat.ps1` | Removes the apps in `config/bloatware.json` (News, Weather, Copilot, Widgets, Clipchamp…), also for new user profiles |
| `privacy` | `scripts/03-privacy.ps1` | Start menu ads/suggestions, Store "suggested" installs, Bing in search, Copilot, Edge startup boost/background mode, advertising ID, feedback prompts: off |
| `performance` | `scripts/04-performance.ps1` | Startup apps off, ASUS diagnostic services Manual, idle Store apps can't run in background, Storage Sense, Game Mode, GPU scheduling, transparency off, **Windows Update can't replace drivers**, Delivery Optimization P2P off, Defender scan at 02:00 when idle, Fast Startup off |
| `dev` | `scripts/05-dev.ps1` | `.wslconfig` (6 GB cap for WSL/Docker), Claude Code MCP servers, git defaults |
| `maintenance` | `scripts/08-maintenance.ps1` | Scheduled task that re-runs debloat + privacy 2 min after every sign-in, so feature updates can't bring bloat back |
| `drivers` | `scripts/06-drivers.ps1` | Checks AMD/NVIDIA driver versions, opens the official download page if outdated |
| `verify` | `scripts/verify.ps1` | Read-only: confirms everything above + checks for freezes / GPU resets in the last 7 days |

```powershell
.\setup.ps1 -Only debloat,privacy     # pick steps
.\setup.ps1 -Skip apps,devdrive       # everything except these
.\setup.ps1 -KeepFastStartup          # leave Fast Startup on
```

Tunables (Dev Drive size/letter, Defender scan time, which apps may run in the background) live in `config/settings.json`.

> **Drivers:** because Windows Update no longer installs drivers, update GPU drivers from the **NVIDIA app** and **AMD Adrenalin**, and chipset/BIOS from **MyASUS**. To undo: Settings → System → About → Device installation settings → Yes.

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
