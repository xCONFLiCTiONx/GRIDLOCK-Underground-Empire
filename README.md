# GRIDLOCK — Underground Empire

**GRIDLOCK — Underground Empire is a 3D gothic-cyberpunk subterranean civilization strategy game built with Godot 4 for Android and desktop.**

Starting from a single geothermal stronghold beneath the surface, you construct and manage a thriving underground metropolis across 5 simultaneous subterranean sectors, research a 12-node tech tree, launch covert shadow operations, repel live 3D rival faction raids, and pursue the Subterranean Singularity.

---

## Why GRIDLOCK — Underground Empire?

- **Mobile city builders are choked by wait timers and pay-to-win gems** — most strategy games stall progress behind real-money microtransactions and forced online servers.
- **Flat 2D menus lack atmosphere** — managing a subterranean empire should feel alive with glowing conduits, orbital 3D caverns, freight shuttles, and active plasma turret defense.
- **Single-map builders run out of strategic depth quickly** — true empire management demands balancing specialized districts, power grids, threat levels, and covert risk/reward.
- **GRIDLOCK delivers a complete offline 3D strategy experience** — five live multi-sector biomes, real-time 3D raid combat, zero paywalls, and procedural assets rebuilt from a zero-dependency Python pipeline.

---

## Key Features

- **5 Simultaneous Subterranean Sectors & 3D Biomes** — Expand from *Obsidian Foundry* (`+25% Power/Minerals`) through *Sunken Aquifer* (`+50% Water`, `+40% Food`), *Crystal Deepworks* (`+50% Minerals`, `+45% Research`), *Neon Sprawl* (`+60% Credits`, `+25% Research`), and *The Abyssal Vault* (`+75% Research`, `+50% Credits`, `+40% Power`)—each running live with distinct cavern lighting, conduits, and 15 terraced build pads.
- **11 Facilities, Level 1–5 Upgrades & Overclocking** — Construct Command & Infrastructure (*Obsidian Citadel*, *Geothermal Reactor*, *Aquifer Bore*, *Bio-Dome Sanctuary*), Civic & Industry (*Habitat Megablock*, *Underground Exchange*, *Deep-Core Foundry*, *Research Nexus*), and Military & Defense (*Aegis Plasma Turret*, *Shadow Ops HQ*, *Aegis Shield Spire*), toggle **Overclock** (`+35% output / +35% power demand`), and unlock Level 4–5 tiers through Research.
- **Live 3D Rival Faction Raids & Active Defense** — Defend against the *Iron Syndicate*, *Hollow Cartel*, and *Abyssal Swarm* as 3D Raider Drones swarm your cavern while *Aegis Plasma Turrets* and your *Obsidian Citadel* fire live plasma beams; trigger **Emergency Turret Overcharge**, project sector-wide hexagonal shield domes, and salvage Credits & Research from defeated waves.
- **12-Node Research & Development Tree** — Unlock permanent empire-wide multipliers, auto-repair, the *Aegis Shield Spire*, Level 5 facility tiers, and the **Subterranean Singularity** victory megaproject across four branches (*Power & Grid*, *Civic & Industry*, *Defense & Ops*, *Experimental*).
- **Shadow Operations & Dynamic Choice Events** — Deploy specialist teams on timed covert missions (*Smuggler Supply Run*, *Syndicate Intel Sweep*, *Rival Reactor Sabotage*, *Deep-Core Extraction*, *Black Vault Heist*) and respond to incoming underground transmissions with immediate strategic trade-offs.
- **10-Stage Empire Campaign + Endless Mode** — Progress through a 10-stage milestone chain with instant reward payouts from initial Foundry construction to conquering all 5 sectors and completing the Singularity, then continue indefinitely in Endless Mode.

---

## How It Works

1. **Establish Your Underground Grid** — Tap any terraced pad in Sector I to build power, water, food, and habitat infrastructure around your Obsidian Citadel.
2. **Optimize & Expand Deeper** — Balance resource surpluses, toggle facility Overclocking, research 12 technologies, and unlock all 5 live subterranean sectors.
3. **Command Defense & Covert Ops** — Deploy Shadow Operations for high-value loot, respond to dynamic choice events, and intercept live 3D Raider Drone waves with plasma turrets and shield spires.
4. **Achieve Hegemony** — Complete the 10-stage campaign and construct the Subterranean Singularity, with automatic JSON autosave and manual save slots keeping your empire safe.

---

## Privacy & Security

- **100% Offline Single-Player** — No always-online DRM, no account sign-in, and no remote servers required to play.
- **Zero Ads, Zero Microtransactions & Zero Telemetry** — Complete strategy gameplay with no pay-to-win timers or tracking SDKs.
- **Local JSON Save Persistence** — Autosaves and manual save slots are stored locally on your device.
- **Reproducible Procedural Asset Pipeline** — All 14 `.glb` 3D models, PBR textures, SVG icons, and GLSL shaders can be regenerated locally with zero external Python packages.

---

## How It Compares

| Capability | Typical Mobile City Builders | GRIDLOCK — Underground Empire |
|---|---|---|
| **Monetization & Timers** | Energy gates, gems & forced ads | 100% offline, zero ads, zero paywalls |
| **World & Simulation** | Single static map | 5 simultaneous live 3D subterranean sectors & biomes |
| **Combat & Defense** | Abstract spreadsheet popups | Live 3D Raider Drone raids, plasma turret beams & shield domes |
| **Engine & Portability** | Proprietary cloud wrappers | Open Godot 4 Mobile renderer targeting Android & desktop |

---

## Architecture & Project Structure

```text
GRIDLOCK-Underground-Empire/
├── .build.ps1                             # Release/Debug Android APK build & adb deploy script
├── gridlock/                              # Godot 4 project root
│   ├── project.godot                      # Godot 4 Mobile renderer & input config
│   ├── export_presets.cfg                 # Android ARM64/x86_64 export preset
│   ├── scenes/main.tscn                   # Main 3D world + HUD scene
│   ├── scripts/
│   │   ├── autoload/game_state.gd         # Global coordinator, autosave, quality profiles
│   │   ├── data/                          # Building, sector, tech, ops & campaign catalogs
│   │   ├── simulation/                    # Multi-sector city simulation & JSON save manager
│   │   ├── world/                         # 3D cavern renderer, orbital camera & freight traffic
│   │   └── ui/                            # Obsidian/Orange/Crimson HUD & theme factory
│   ├── assets/                            # Generated 3D .glb models, PBR textures, icons, shaders
│   └── tools/generate_assets.py           # Zero-dependency Python 3D glTF 2.0 & PBR generator
└── builds/                                # Exported Android APKs (gitignored)
```

---

## Requirements & Building

- **Godot Engine 4.7+** (with Android Export Templates installed)
- **Android SDK** & **JDK 17+** (for APK export and `adb` deployment)
- **Python 3.8+** (optional — only needed to regenerate procedural `.glb` models, PBR textures, icons, and shaders)

```powershell
# Optional: regenerate procedural 3D models & PBR textures (zero external packages)
python3 .\gridlock\tools\generate_assets.py

# Build Release Android APK
.\.build.ps1

# Build, install, and launch on a connected Android device via adb
.\.build.ps1 -Deploy

# Run on desktop for testing
Godot_v4.7.2-stable_win64.exe --path .\gridlock --windowed --resolution 1280x720
```

---

## Controls

| Action | Android Touch | Desktop Mouse |
| :--- | :--- | :--- |
| **Select Pad / Facility** | Tap | Left-Click |
| **Pan Camera** | 1-Finger Drag | Left-Click Drag |
| **Zoom In / Out** | 2-Finger Pinch | Mouse Wheel |
| **Orbit / Rotate Camera** | 2-Finger Twist | Right-Click Drag |
| **Recenter View** | Top-Right Recenter Button | Top-Right Recenter Button |

---

## License

All rights reserved — **xCONFLiCTiONx Studios**.
