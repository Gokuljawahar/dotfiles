# Linux (planned)

Same idea as [`../windows`](../windows/): one entry script, config-driven, idempotent, with a verify step.

## Planned layout

```
linux/
├── setup.sh              entry point: detects the distro and runs the matching steps
├── config/
│   ├── packages.common   tools wanted on every distro (git, gh, curl, neovim, …)
│   ├── packages.apt      Debian / Ubuntu specific
│   ├── packages.dnf      Fedora specific
│   └── packages.pacman   Arch specific
├── scripts/
│   ├── 01-packages.sh    install from the lists above via the distro's package manager
│   ├── 02-dev.sh         nvm/node, rustup, python, docker
│   ├── 03-gpu.sh         NVIDIA driver + PRIME offload on hybrid laptops
│   ├── 04-dotfiles.sh    symlink shell/editor configs (bash/zsh, git, nvim)
│   └── verify.sh         read-only health check
└── home/                 config files symlinked into $HOME (.bashrc, .gitconfig, …)
```

## Notes for this laptop (ASUS TUF A15 FA506NCG)
- **AMD Radeon 780M:** works out of the box (kernel `amdgpu` + Mesa).
- **NVIDIA RTX 3050:** install the proprietary driver (Ubuntu: *Additional Drivers*, Fedora: RPM Fusion `akmod-nvidia`, Arch: `nvidia-open`). Run apps on it with `prime-run` / `__NV_PRIME_RENDER_OFFLOAD=1`.
- **ASUS hotkeys / fan modes / GPU switching:** [`asusctl` + `supergfxctl`](https://asus-linux.org).
- **Dual-boot with Windows:** turn off Windows Fast Startup (`..\windows\setup.ps1 -DisableFastStartup`) so the Windows drive is not left locked.
