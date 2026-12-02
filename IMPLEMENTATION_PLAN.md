# GRIDLOCK — UNDERGROUND EMPIRE
## Implementation Plan & Phased Roadmap

---

## Phase 0 — Project Foundation (Current Sprint)
- [x] Inspect workspace and concept boards (`01`, `02`, `03`).
- [ ] Install Godot 4.7.2 + Android Export Templates and verify Android SDK/JDK/ADB path.
- [ ] Configure Godot 4 Mobile Vulkan project (`gridlock/project.godot`) in landscape orientation with safe-area UI scaling.
- [ ] Configure Android export preset (`export_presets.cfg`) and `.build.ps1` build/deploy script.
- [ ] Create `.gitignore` covering build outputs, APKs, keystores, and Godot `.godot/` cache.

## Phase 1 — Visual Vertical Slice: Sector 01 — The Foundry (Current Sprint — Visual Quality Gate)
- [ ] Build automated Python PBR texture & glTF 2.0 (`.glb`) generator (`tools/generate_assets.py`):
  - High-detail multi-part `.glb` meshes + baked albedo/normal/roughness/emissive maps for all 6 signature buildings:
    1. Central Command Spire
    2. Power Generator
    3. Water Extractor
    4. Filtration Plant
    5. Food Hydroponics
    6. Residential Block
  - Stepped subterranean cavern basin, industrial deck plates, glowing conduit trenches, transit bridges, towering cavern rock walls, support pillars, and transport pods.
- [ ] Write custom `.gdshader` effects:
  - Pulsing cyan power conduit shader
  - Central Command volumetric energy beam & holographic ring shader
  - Descending cavern atmospheric light-shaft shader
  - Holographic valid/invalid placement ghost shader
- [ ] Assemble `sector_foundry.tscn` with ACES Filmic tonemapping, HDR multi-level Bloom, depth/height cavern fog, directional + accent lighting, GPU steam/dust particles, and animated ambient transport pods.
- [ ] Build damped touch camera controller (pan, pinch-zoom, rotate, recenter, raycast picking).
- [ ] Implement core economy & city simulation (Credits, Power, Water, Food, Minerals, Population; production/consumption rates; construction & Level 1–3 upgrades; pause/1x/2x/3x speed; Phase 1 stabilization objective).
- [ ] Implement versioned JSON autosave + manual save slots + Android pause/resume lifecycle persistence.
- [ ] Build custom GRIDLOCK tactical command-center HUD (custom SVG vector icons, compact top resource bar with net rates, left tactical rail, contextual building inspector, bottom build catalog, objective tracker, pause/settings/quality profile modal).
- [ ] Export installable Android `.apk`, deploy to `Medium_Phone` Android emulator, test core loop + touch + save/resume, and capture real Android screenshots for visual QA.

## Phase 2 — Core City Expansion (Next Backlog)
- Damage/repair incidents, maintenance costs, workforce/specialist assignment, storage capacity buildings (Battery, Logistics Depot), Mining Rig & Refinery, detailed Resource Breakdown drawer.

## Phase 3 — Progression & Sector Map (Backlog)
- 6-branch Research Tree UI & tech unlocks, Strategic Sector Map screen, unlocking Sector 02 (The Reservoir) & Sector 03 (The Deepworks) with unique visual identities.

## Phase 4 — Threats, Events, Factions & Operations (Backlog)
- Event modal with branching consequences, Defense Turrets/Shields/Sensors, rival factions (Directorate, Free Settlements, Ashen Collective), strategic Operations missions.

## Phase 5 & 6 — Full Campaign Polish & Release Readiness (Backlog)
- Remaining sectors (Neon District, Archive, Black Reach), Deep Core endgame project, atmospheric soundtrack & SFX, contextual onboarding tutorial, release signing & device matrix QA.
