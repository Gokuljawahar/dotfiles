# Hardware notes: ASUS TUF Gaming A15 FA506NCG

| Part | Detail |
|---|---|
| CPU | AMD Ryzen 7 8845HS (8C/16T) |
| GPU | AMD Radeon 780M (iGPU, drives the panel) + NVIDIA GeForce RTX 3050 Laptop |
| RAM | 1 × 16 GB Samsung `M425R2GA3EB0-CWMOL` DDR5-5600 SO-DIMM, **2 slots**, max 64 GB |
| SSD | WD PC SN5000S 512 GB NVMe |
| Display | 1920×1080 @ 144 Hz |
| BIOS | FA506NCG.306 (Aug 2026) |

## Top upgrade: second RAM stick (dual-channel)
Single-channel RAM halves memory bandwidth, which hurts the Radeon 780M the most (it has no memory of its own).

Buy **16 GB DDR5-5600 SO-DIMM**:
1. Samsung `M425R2GA3BB0-CWM` (or any `M425R2GA3…`): exact match
2. Crucial `CT16G56C46S5`
3. Kingston `KVR56S46BS8-16` / FURY Impact `KF556S40IB-16`

Avoid DDR4, desktop DIMMs, and 4800 MT/s sticks. First boot after install may show a black screen for 1–2 minutes (memory training).

## Armoury Crate / MyASUS
- **Fn + F5** cycles Silent / Performance / Turbo.
- GPU Mode **Ultimate** (dGPU direct, needs reboot) for gaming on AC; **Standard** for daily use.
- MyASUS → Battery Health Charging → **Balanced (80%)** if mostly plugged in.
