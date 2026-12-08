# RCA: Windows freezes when opening Teams (6–7 Dec 2026)

**Machine:** ASUS TUF Gaming A15 FA506NCG · Ryzen 7 8845HS · Radeon 780M + RTX 3050 Laptop · 16 GB DDR5 · Windows 11 26H2 (build 26300)

## Symptom
Opening Microsoft Teams froze the screen and input completely; the only way out was holding the power button.

## Evidence
| | Freeze 1 | Freeze 2 |
|---|---|---|
| Event 41 / 6008 (unexpected shutdown) | 7 Dec 00:03 | 7 Dec 20:57 |
| Bugcheck code | 0 (no BSOD) | 0 (no BSOD) |
| OS still logging after the freeze | until ~00:05 | until ~21:05 (Defender, network, notifications) |
| Teams activity during the freeze | WebView2 profile write 00:05:05 | WebView2 **GPU shader cache** writes 21:05:21 |
| GPU timeout/recovery events (Event 4101) | none | none |

- No bugcheck, no dump, and the kernel kept logging for minutes after the "shutdown" time. That means the **display/GPU path hung**, not the OS.
- Teams (Edge WebView2, GPU-accelerated) was actively compiling shaders inside both freeze windows.
- No TDR events: the hang was not detected or recovered by Windows' GPU watchdog.

## Root cause
Hybrid-graphics laptop (AMD iGPU drives the panel, NVIDIA dGPU switches in) running **generic Windows Update GPU drivers more than a year older than the OS**, installed during the 7 Dec reinstall:
- AMD Radeon 780M `32.0.21030.2001` (Sept 2025)
- NVIDIA RTX 3050 `32.0.15.7305` / 573.05 (Apr 2025)

GPU-accelerated WebView2 rendering in Teams, often right after resume from Modern Standby, triggered a driver hang without TDR recovery.

## Fix (8 Dec 2026)
| | Before | After |
|---|---|---|
| AMD Radeon 780M | 32.0.21030.2001 | **32.0.32029.2010** (Adrenalin 26.11.2) |
| NVIDIA RTX 3050 | 573.05 | **621.47** Game Ready |

Plus: startup cleanup (Docker, Edge, Teams), bloatware removal, WSL memory cap. RAM in use at idle dropped from 10.1 GB to 5.6 GB.

## If it happens again
1. Press **Win + Ctrl + Shift + B** (restarts the graphics driver) before forcing power off.
2. Run `.\setup.ps1 -Only verify` and check the Stability section.
