# GRIDLOCK — UNDERGROUND EMPIRE
## Technical Architecture

**Engine:** Godot 4.7.2 (Mobile Vulkan Renderer, GDScript 2.0 typed)  
**Target Platform:** Android (ARM64 + x86_64 for emulator testing, minSdk 26, targetSdk 35, Landscape)

---

## 1. Architectural Principles
1. **Strict Separation of Concerns:** Simulation logic (`scripts/simulation/`) has zero dependency on 3D rendering (`scripts/world/`) or UI (`scripts/ui/`). State flows via typed signals through a lightweight EventBus / SimulationController.
2. **Data-Driven Definitions:** Buildings, resources, sector pad layouts, and campaign objectives are defined in structured data modules (`scripts/data/`), making balancing and expansion clean.
3. **Deterministic Tick Simulation:** Fixed-interval simulation ticks (scaled by `0x` Pause, `1x`, `2x`, `3x`) ensure reproducible economy calculations and clean serialization.
4. **Versioned Local Saves + Android Lifecycle Safety:** JSON save format with `schema_version`, autosave on interval and immediately on Android `NOTIFICATION_APPLICATION_PAUSED` / `NOTIFICATION_APPLICATION_FOCUS_OUT` so backgrounding never loses progress.
5. **Mobile Performance First:** Shared PBR textures, instanced/reused `.glb` meshes, budgeted dynamic lights, mobile-tuned shadow cascades, and runtime Low / Medium / High quality profiles.

---

## 2. Project Directory Layout
```text
gridlock/
├── project.godot                 # Godot 4 Mobile Vulkan config, landscape, input, autoloads
├── export_presets.cfg            # Android APK export configuration
├── assets/
│   ├── models/                   # Procedural high-detail .glb buildings, terrain, props
│   ├── textures/                 # Baked PBR albedo, normal, roughness/metallic, emissive PNGs
│   ├── shaders/                  # Custom .gdshader (conduits, core beam, light shaft, ghost)
│   └── icons/                    # Custom SVG tactical icons & app launcher icon
├── scenes/
│   ├── main.tscn                 # Root bootstrap scene (World3D + HUD + Audio/FX)
│   ├── world/
│   │   └── sector_foundry.tscn   # Sector 01 — The Foundry 3D cavern & build pads
│   └── ui/
│       └── hud.tscn              # Landscape command-center HUD
├── scripts/
│   ├── autoload/
│   │   └── game_state.gd         # Thin coordinator linking Simulation, SaveManager, Settings
│   ├── data/
│   │   ├── building_catalog.gd   # All building definitions, costs, outputs, upgrade tiers
│   │   ├── sector_data.gd        # Sector 01 pad coordinates, terrain tiers, initial layout
│   │   └── campaign_data.gd      # Campaign objectives & milestones
│   ├── simulation/
│   │   ├── economy_sim.gd        # Resource stocks, capacities, net rates, shortages
│   │   ├── building_instance.gd  # Building runtime state, lifecycle, level, efficiency
│   │   ├── city_simulation.gd    # Master tick engine, placement, upgrades, objectives
│   │   └── save_manager.gd       # Versioned JSON autosave & manual save slots
│   ├── world/
│   │   ├── camera_rig.gd         # Damped touch pan, pinch-zoom, two-finger rotate, recenter
│   │   ├── sector_renderer.gd    # 3D building spawning, upgrade visuals, selection ring, ghost
│   │   └── ambient_traffic.gd    # Animated transport pods/drones along transit paths
│   └── ui/
│       ├── hud_controller.gd     # Top bar, left rail, inspector, build bar, objective card
│       ├── theme_factory.gd      # Programmatic GRIDLOCK tactical dark theme & styles
│       └── settings_modal.gd     # Quality profiles (Low/Med/High), Save/Load, Reset
└── tools/
    └── generate_assets.py        # Self-contained Python PBR texture + glTF 2.0 (.glb) generator
```

---

## 3. Core Systems Breakdown

### A. Simulation (`scripts/simulation/`)
- **Resources:** `credits`, `power` (grid balance: produced vs consumed), `water`, `food`, `minerals`, `population` (and `housing_capacity`).
- **Lifecycle:** `UNDER_CONSTRUCTION` → `OPERATIONAL` → `LOW_POWER` / `DAMAGED` → `REPAIRING`.
- **Upgrades (Levels 1–3):** Increase output/capacity and visually evolve the 3D structure (additional architectural tier / intensified emissive glow / beacon upgrade).
- **Campaign Objective (Phase 1):** *"Stabilize Sector 01 — The Foundry"*:
  1. Maintain positive Power, Water, and Food surplus.
  2. Reach **120 Population** across upgraded/built housing.
  3. Upgrade **Central Command** to Level 2.

### B. 3D Presentation & Camera (`scripts/world/`)
- **Camera Rig:** Smoothly damped isometric/three-quarter pivot camera (`pitch ~36°`, adjustable yaw, tuned min/max zoom, clamped pan bounds within the cavern). Supports both **multi-touch Android gestures** (1-finger pan, 2-finger pinch zoom & twist rotate, tap raycast) and desktop mouse/wheel fallback.
- **Raycast Selection:** Tapping a building opens the right-side Contextual Inspector and activates an animated cyan selection ring. Tapping an empty build pad enters Placement Mode with a holographic green/red ghost preview and explicit Confirm/Cancel controls.

### C. Save & Android Lifecycle (`save_manager.gd`)
- Saves to `user://saves/autosave.json` and manual slots `user://saves/slot_1.json`..`slot_3.json`.
- Stores `schema_version`, timestamp, game day/time, speed, all resource stocks, all placed buildings (id, pad_id, type, level, state, construction_progress, health), and completed milestones.
- Hooks `NOTIFICATION_APPLICATION_PAUSED` and `NOTIFICATION_WM_CLOSE_REQUEST` for automatic persistence.
