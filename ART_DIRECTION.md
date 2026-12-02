# GRIDLOCK — UNDERGROUND EMPIRE
## Art Direction & Visual Style Guide

**Studio:** xCONFLiCTiONx Studios  
**Engine / Renderer:** Godot 4.7+ (Mobile Vulkan Renderer, ACES Filmic Tonemapping, Multi-Level HDR Bloom, Depth & Height Atmospheric Fog)  
**Target Orientation:** Landscape (16:9 / 20:9 / 21:9 Android safe-area responsive)

---

## 1. Visual Pillar
GRIDLOCK depicts a monumental subterranean civilization carved into a vast natural cavern. Every frame must feel **enormous, dense, atmospheric, inhabited, and engineered**—never a flat mobile grid of cubes.

### Core Visual References
- **Board 01 (`01_GRIDLOCK_Concept_Pitch_Board.png`):** Towering verticality, signal-red focal accents on danger/faction/alerts, dense layered cavern depths, dramatic silhouette contrast.
- **Board 02 (`02_GRIDLOCK_Gameplay_Overview_Board.png`):** Isometric/three-quarter gameplay framing, glowing cyan Central Command energy spire, radial glowing conduit streets, warm amber lit windows across industrial blocks, clean dark tactical HUD with compact top resource bar and left icon rail.
- **Board 03 (`03_GRIDLOCK_UI_and_Systems_Board.png`):** Command-center UI precision, dark gunmetal panels with crisp 1px metallic borders, sharp sans-serif hierarchy, bottom contextual build bar with custom vector icons, right-side sector/building status panel.

---

## 2. Color System
| Role | Hex | Usage |
|---|---|---|
| **Abyssal Void** | `#070A10` | Deep cavern chasms, background sky/fog floor |
| **Obsidian Slate** | `#0E131D` | Primary HUD panel surfaces, dark steel structural undersides |
| **Gunmetal Surface** | `#161E2B` | Building armor plating, raised HUD cards, deck foundations |
| **Cold Steel** | `#2A3648` | Brushed metal trusses, buttresses, UI borders (`1px`), walkways |
| **Signal Cyan (Energy / Tech)** | `#00D8FF` | Central Command core beam, power conduits, research, active tech selection |
| **Electric Blue (Water / Data)** | `#2E8CFF` | Water extractors, filtration vats, tactical highlights |
| **Industrial Amber (Heat / Life)** | `#F59E0B` | Illuminated apartment windows, streetlamps, hydroponic warmth, mining furnaces |
| **Hydroponic Emerald (Bio)** | `#10B981` | Bio-dome foliage glow, positive resource trends, valid placement ghost |
| **Signal Red (Alert / Faction)** | `#EF4444` | Critical warnings, shortages, invalid placement, faction/defense alerts, GRIDLOCK brand accent |
| **Primary Text** | `#F1F5F9` | HUD values, headings, primary labels |
| **Muted Text** | `#8B9BB4` | Secondary labels, rates, metadata |

**Restraint Rule:** Red is strictly reserved for alerts, danger, defense, and brand identity. Cyan and amber carry the city's living illumination against dark graphite/gunmetal architecture.

---

## 3. Materials & Lighting
- **PBR Material Language:** Brushed gunmetal steel (high metallic `0.75–0.85`, roughness `0.32–0.45`), dark poured concrete (`metallic 0.05`, `roughness 0.82`), dark architectural glass (`metallic 0.2`, `roughness 0.12`), striated basalt cavern rock (`roughness 0.90`), and HDR emissive surfaces (`energy 2.0–4.5`) for windows, reactor coils, and conduits.
- **Lighting Rig (Sector 01 — The Foundry):**
  - **Directional Key Light:** Cool cavern-shaft moonlight/surface-vent blue-white (`#A6C8FF`, soft PCF shadows) at ~48° elevation to carve crisp silhouettes across stepped decks.
  - **Ambient / Cavern Bounce:** Deep slate-navy hemisphere fill (`#101929`) so shadow sides retain architectural readability without crushing to pure black.
  - **Localized Accent Lights:** Carefully budgeted mobile omni-lights at the Central Command spire (cyan), industrial forge/generator bay (warm amber), and cavern chasm rim.
  - **Atmospheric Depth:** Exponential depth fog + subtle height fog rising from the lower chasm (`#09101C`), plus translucent volumetric-style descending light shafts from the upper cavern aperture.
  - **Post-Processing:** ACES Filmic tonemapper + restrained HDR Glow/Bloom (threshold `1.05`, soft multi-level bloom) so cyan cores and amber windows glow without washing out detail.

---

## 4. Architectural Silhouettes (Phase 1 — 6 Signature Buildings)
Every building is a multi-part, textured, UV-mapped, emissive-lit `.glb` structure with distinct silhouette and upgrade-tier visual progression (Levels 1–3 add structural spires/modules, increased emissive intensity, and upgraded beacon accents):
1. **Central Command Spire:** Monumental octagonal tiered citadel with 4 sloped steel buttresses, central glowing cyan energy column, upper command ring, and rotating holographic beacon halo.
2. **Power Generator:** Heavy twin-turbine industrial reactor hall with recessed glowing cyan plasma coils, heat-sink fins, and twin exhaust chimneys emitting subtle steam.
3. **Water Extractor:** Tall deep-bore industrial derrick with pressurized electric-blue cistern tanks, vertical drill mast, and armored intake manifolds.
4. **Filtration Plant:** Dual domed purification chambers with glowing teal/blue treatment vats, connecting overhead pipelines, and perimeter service deck.
5. **Food Hydroponics:** Terraced dark-glass vaulted bio-domes framed by gunmetal structural ribs, glowing with warm amber/emerald interior grow bays.
6. **Residential Block:** Brutalist stepped steel habitat tower with dense warm-amber illuminated apartment window grids, sky-bridge balconies, and rooftop ventilation/comms arrays.

---

## 5. Ambient Life & Motion
- Illuminated **transport pods / cargo drones** gliding along elevated transit bridges and orbital cavern lanes.
- **Animated power conduit shaders** pulsing cyan energy outward from Central Command into connected pads.
- **GPU particle emitters**: subtle rising steam plumes from generators/vents and drifting cavern dust motes catching the overhead light shafts.
- **Rotating beacon rings** on Central Command and subtle pulsing emissive cores on operational facilities.

---

## 6. Tactical Command-Center UI Rules
- **No default engine UI.** Custom dark gunmetal theme (`#0E131D` @ 90% opacity, `1px` `#2A3648` border, crisp `4px` beveled corners, glowing cyan/amber/red state edges).
- **Custom vector SVG icons** for all resources, navigation tabs, and building categories (zero emoji).
- **Touch ergonomics:** Minimum `48dp` interactive targets, one-tap selection, clear confirm/cancel on placement, landscape safe-area margins for notches/cutouts.
- **Visual Quality Profiles:** `Low` (shadows off, lower bloom/particles, 75% scale), `Medium` (PCF shadows, standard bloom, balanced particles — default mobile), `High` (sharp shadows, full multi-pass bloom, full ambient traffic & particles).
