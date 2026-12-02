# GRIDLOCK — Underground Empire

> **BUILD · MANAGE · EXPAND · SURVIVE**  
> A 3D gothic-cyberpunk subterranean civilization strategy game built with **Godot 4** for **Android** (and desktop testing).

From a single geothermal stronghold beneath the surface, construct a sprawling subterranean metropolis across **5 distinct underground sectors**, research advanced technologies, deploy covert shadow operations, repel live 3D rival faction raids, and claim total underground hegemony.

---

## Key Features

### 5 Playable Subterranean Sectors & Dynamic 3D Biomes
Expand your empire deeper underground—every unlocked sector runs simultaneously in the live simulation and transforms the 3D cavern atmosphere, lighting, conduits, and resource bonuses:
- **Sector I — Obsidian Foundry**: Volcanic fissures & industrial viaducts (`+25% Power`, `+25% Minerals`)
- **Sector II — Sunken Aquifer**: Bioluminescent hydro-basin (`+50% Water`, `+40% Food`)
- **Sector III — Crystal Deepworks**: Amethyst veins & quantum quarries (`+50% Minerals`, `+45% Research`)
- **Sector IV — Neon Sprawl**: Black-market cyberpunk metropolis (`+60% Credits`, `+25% Research`)
- **Sector V — The Abyssal Vault**: Crimson-lit deep-core fortress (`+75% Research`, `+50% Credits`, `+40% Power`)

### 11 Facilities, Level 1–5 Upgrades & Overclocking
Construct and evolve your subterranean skyline across 15 terraced megacity build pads per sector:
- **Command & Infrastructure**: *Obsidian Citadel*, *Geothermal Reactor*, *Aquifer Bore*, *Bio-Dome Sanctuary*
- **Civic & Industry**: *Habitat Megablock*, *Underground Exchange*, *Deep-Core Foundry*, *Research Nexus*
- **Military & Defense**: *Aegis Plasma Turret*, *Shadow Ops HQ*, *Aegis Shield Spire* (projects a sector-wide hexagonal energy dome)
- Toggle **Overclock (+35% output / +35% power demand)**, repair raid damage, and unlock **Level 4–5** tiers through Research.

### 12-Node Research & Development Tree
Four specialized branches (*Power & Grid*, *Civic & Industry*, *Defense & Ops*, *Experimental*) unlock permanent empire-wide multipliers, auto-repair, the *Aegis Shield Spire*, Level 5 upgrades, and the **Subterranean Singularity** victory megaproject.

### Live 3D Rival Faction Raids & Defense
As your empire grows, Threat builds toward raids from the **Iron Syndicate**, **Hollow Cartel**, and **Abyssal Swarm**:
- Hostile 3D **Raider Drones** swarm into the cavern while your **Aegis Plasma Turrets** and **Obsidian Citadel** actively fire plasma laser beams to intercept them.
- Trigger **Emergency Turret Overcharge** during an attack to cut incoming raid strength, salvage Credits & Research from defeated waves, or repair damaged facilities if breached.

### Shadow Operations & Dynamic Events
- **Shadow Operations Command**: Deploy specialist teams on timed covert missions (*Smuggler Supply Run*, *Syndicate Intel Sweep*, *Rival Reactor Sabotage*, *Deep-Core Extraction*, *Black Vault Heist*) with success odds boosted by your *Shadow Ops HQ* and *Defense Rating*.
- **Dynamic Choice Events**: Respond to incoming underground transmissions (refugee convoys, geothermal surges, black-market dealers, recon probes, ancient caches, aquifer fractures) with immediate strategic trade-offs.

### 10-Stage Empire Campaign + Endless Mode
Follow a continuous 10-stage milestone chain with instant **Claim Milestone Reward** payouts all the way from establishing the Foundry to conquering all 5 sectors and completing the Singularity—followed by open-ended Endless Mode.

---

## Architecture & Project Structure

```text
GRIDLOCK-Underground-Empire/
├── .build.ps1                             # Release/Debug Android APK build & adb deploy script
├── gridlock/                              # Godot 4 project root
│   ├── project.godot                      # Godot 4 Mobile renderer & input config
│   ├── export_presets.cfg                 # Android ARM64/x86_64 export preset
│   ├── scenes/
│   │   └── main.tscn                      # Main 3D world + HUD scene
│   ├── scripts/
│   │   ├── autoload/game_state.gd         # Global coordinator, autosave, quality profiles
│   │   ├── data/
│   │   │   ├── building_catalog.gd        # 11 facility definitions & upgrade scaling
│   │   │   ├── sector_data.gd             # 5 playable sectors, biomes & 15 pad layouts
│   │   │   ├── tech_catalog.gd            # 12 technologies across 4 branches
│   │   │   └── ops_and_events_catalog.gd  # Covert ops, choice events & 10 campaign stages
│   │   ├── simulation/
│   │   │   ├── city_simulation.gd         # Decoupled multi-sector empire simulation
│   │   │   ├── building_instance.gd       # Per-facility level, health, state & overclock
│   │   │   └── save_manager.gd            # JSON autosave & manual save slot persistence
│   │   ├── world/
│   │   │   ├── sector_renderer.gd         # 3D cavern, skyline, biomes, raids & shield dome
│   │   │   ├── camera_rig.gd              # Damped orbital touch/mouse camera & ray picking
│   │   │   └── ambient_traffic.gd         # Animated subterranean freight shuttles
│   │   └── ui/
│   │       ├── hud_controller.gd          # Obsidian/Orange/Crimson HUD & all modals
│   │       └── theme_factory.gd           # Programmatic dark tactical UI design system
│   ├── assets/                            # Generated 3D .glb models, PBR textures, icons, shaders
│   └── tools/
│       └── generate_assets.py             # Zero-dependency Python 3D glTF 2.0 & PBR generator
└── builds/                                # Exported Android APKs (gitignored)
```

---

## Requirements

- **Godot Engine 4.7+** (with Android Export Templates installed)
- **Android SDK** & **JDK 17+** (for APK export and `adb` deployment)
- **Python 3.8+** (optional — only needed if regenerating procedural `.glb` models, PBR textures, icons, and shaders)

---

## Building & Running

### 1. Regenerate Procedural 3D Models & Textures (Optional)
All 14 `.glb` 3D models, PBR textures, SVG icons, and GLSL shaders can be rebuilt from scratch using Python's standard library (zero external packages):

```powershell
python3 .\gridlock\tools\generate_assets.py
```

### 2. Build Release Android APK
Run the PowerShell build script from the repository root (defaults to `Release`):

```powershell
.\.build.ps1
```

### 3. Build, Install & Launch on a Connected Android Device
Connect an Android device with USB Debugging enabled and pass `-Deploy`:

```powershell
.\.build.ps1 -Deploy
```

### 4. Run on Desktop (Testing)
Open `gridlock/project.godot` in Godot 4 and press **F5**, or run from CLI:

```powershell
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
