# dotfiles

My machine setup as code: one place to rebuild any of my machines from scratch, per operating system.

| OS | Folder | Status |
|---|---|---|
| Windows 11 | [`windows/`](windows/) | ✅ Apps, debloat, privacy, performance, dev environment, drivers, health check |
| Linux | [`linux/`](linux/) | 🚧 Planned |

## Quick start

**Windows** (PowerShell):
```powershell
winget install --id Git.Git -e --source winget
git clone https://github.com/Gokuljawahar/dotfiles.git $HOME\dotfiles
cd $HOME\dotfiles\windows
Set-ExecutionPolicy -Scope Process Bypass -Force
.\setup.ps1
```

**Linux:** see [`linux/README.md`](linux/README.md).

## Layout

```
dotfiles/
├── windows/          PowerShell setup for Windows 11 (see windows/README.md)
│   ├── setup.ps1
│   ├── config/       apps.json, bloatware.json, wslconfig
│   ├── scripts/      one script per step + verify.ps1
│   └── docs/         RCA write-ups, hardware notes
└── linux/            per-distro setup (planned)
```

## Principles
- **Idempotent:** every script is safe to re-run; it skips what is already done.
- **Config over code:** app lists and removals live in JSON/text config, not inside scripts.
- **No secrets:** sign-ins, tokens and keys are never committed. Each OS README lists what to log in to by hand.
- **Verify:** each OS has a read-only check that confirms the machine matches the config.

> ⚠️ These scripts change system settings and remove apps. Read the config files before running them on your own machine.
