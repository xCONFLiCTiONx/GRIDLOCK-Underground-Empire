# GRIDLOCK — UNDERGROUND EMPIRE
## Full Game Scope & Gemini Implementation Brief

**Studio:** xCONFLiCTiONx Studios  
**Platform:** Android first  
**Genre:** 3D underground city builder / strategy / survival / management  
**Working tagline:** BUILD. MANAGE. EXPAND. SURVIVE.  
**Product goal:** A premium-feeling, single-player strategy game with a distinctive visual identity, meaningful systems, strong progression, and a polished mobile interface.

---

# 0. NON-NEGOTIABLE CREATIVE DIRECTION

GRIDLOCK must look exceptionally good. Visual quality is a core product requirement and must be designed into the project from the beginning—not postponed until after gameplay.

The target is a premium science-fiction game aesthetic: a vast subterranean civilization carved into an enormous natural cavern, with dense architecture, layered depth, industrial infrastructure, atmospheric haze, volumetric-looking light, illuminated windows, animated machinery, moving transport, glowing conduits, and carefully composed camera views.

The world should feel inhabited, immense, expensive, and believable. Avoid the appearance of a generic mobile city-builder.

## Visual identity
- Primary palette: near-black graphite, gunmetal, cold steel, deep navy.
- Accent palette: controlled signal red, electric cyan/blue, warm industrial amber.
- Red is reserved for danger, faction identity, critical alerts, and selected highlights. Do not make the entire world red.
- Blue/cyan communicates technology, power, research, and data.
- Amber communicates industry, heat, logistics, and resource activity.
- Materials: brushed metal, concrete, dark glass, ceramic panels, exposed pipes, structural ribs, illuminated signage.
- Lighting: strong readable silhouettes, localized emissive lights, realistic shadowing, layered atmospheric depth, restrained bloom, and high contrast without crushing detail.
- Architecture: monumental underground scale, vertical towers, bridges, transit lines, industrial decks, cavern walls, support structures, and deep shafts.
- UI: premium command-center design, clean hierarchy, crisp typography, custom icons, subtle motion, consistent spacing, and excellent touch targets.

## Absolute visual prohibitions
Do not ship primitive cubes as final buildings, flat colored terrain, default engine UI, emoji as production icons, random unrelated asset packs, blurry stretched textures, unreadable tiny text, cluttered HUDs, or placeholder buttons. Temporary greybox assets are acceptable only during early prototyping and must be replaced before a milestone is called visually complete.

Use coherent assets. If final 3D assets are not yet available, create a deliberate cohesive stylized-realistic placeholder set—not a mixture of unrelated primitives.

## Reference images
The supplied ZIP contains three concept boards. Treat them as mood and quality references, not literal UI specifications. They communicate the intended world scale, architecture, color language, density, lighting, and strategic interface presentation. Recreate the spirit with a consistent original design; do not copy accidental text or artifacts from generated reference boards.

---

# 1. GAME PREMISE

The surface world has become unstable and increasingly hostile. Beneath it lies a vast network of caverns, abandoned industrial installations, buried transit systems, and unexplored geological regions.

The player inherits a failing underground outpost: a damaged power core, limited water, a small population, unreliable food production, and only one secured sector. The player must transform this outpost into a powerful underground civilization.

The central fantasy is watching a tiny, vulnerable settlement become a sprawling, illuminated subterranean empire. Every expansion creates opportunity and risk. More citizens require more food, water, housing, healthcare, power, security, and logistics. Deeper sectors provide valuable resources but introduce environmental hazards, infrastructure challenges, and rival factions.

The player is the strategic governor. The game is about planning, prioritization, trade-offs, and long-term consequences—not direct character control or a twitch shooter.

## Core gameplay loop
1. Inspect the city, sector status, production, and threats.
2. Identify the current bottleneck.
3. Build, upgrade, research, assign staff, or launch an operation.
4. Let the simulation advance and observe the consequences.
5. Respond to events, shortages, breakdowns, and rival activity.
6. Secure resources and unlock the next sector.
7. Expand, specialize, and improve the empire.

The loop must produce frequent meaningful decisions. Avoid making progression depend on long idle timers or pay-to-wait mechanics.

---

# 2. PLAYER EXPERIENCE AND CAMERA

## Primary view
A beautiful, readable 3D isometric/three-quarter city view. The camera should reveal depth, verticality, infrastructure, and the scale of the cavern. It must remain legible on a phone.

## Camera controls
- One-finger drag: pan.
- Pinch: zoom in/out with carefully tuned limits.
- Two-finger drag or dedicated control: rotate in supported views.
- Tap a building: select it and open a contextual information panel.
- Tap an empty buildable location: enter placement mode.
- Camera easing should feel smooth and deliberate, never floaty.
- Provide a one-tap recenter/home-camera action.

## City presentation
- Multiple elevation levels and visible connections between them.
- Buildings should have distinct silhouettes and readable functions.
- Ambient activity: tiny transport vehicles, moving lifts, ventilation, animated lights, machinery, citizens, and subtle environmental motion.
- The city must remain visually attractive at normal gameplay zoom, not only in close-up screenshots.
- Provide quality settings so lower-end Android devices can reduce shadows, effects, and decorative activity.

---

# 3. WORLD STRUCTURE AND SECTORS

The underground world is divided into connected sectors. Each sector has a distinct identity, resources, hazards, and strategic value.

Initial campaign map:
- Sector 01 — The Foundry: starting outpost; basic construction, power, water, housing, and food.
- Sector 02 — The Reservoir: water-rich caverns; water processing, filtration, flooding risk.
- Sector 03 — The Deepworks: mineral deposits, heavy industry, heat and structural hazards.
- Sector 04 — The Neon District: commerce, advanced housing, culture, and population growth.
- Sector 05 — The Archive: research infrastructure, lost technology, story discoveries.
- Sector 06 — The Black Reach: dangerous frontier, rare materials, hostile activity, endgame expansion.

Each sector should have a recognizable visual language and a reason to visit it. Do not make sectors merely recolored copies of one another.

## Exploration and unlocking
- Sectors are initially obscured or inaccessible.
- Unlocking requires a combination of technology, resources, infrastructure, and/or operations.
- The player must establish a viable connection before a sector contributes to the empire.
- New sectors introduce new building options, resource chains, events, and story fragments.
- Show the sector map as a separate strategic view with connections, ownership, hazards, and discovered points of interest.

---

# 4. BUILDING SYSTEM

Buildings are the primary expression of player strategy. They must be visually distinct, upgradeable, and connected to a meaningful simulation.

## Building categories
### Command and civic
- Central Command: core headquarters, unlocks systems and governs the empire.
- Residential Blocks: increase housing capacity.
- Habitation Towers: high-density housing with higher service requirements.
- Medical Center: treats illness and improves population resilience.
- Security Office: supports policing and incident response.
- Recreation / Civic Hub: improves morale and quality of life.

### Infrastructure
- Power Generator: produces energy; different technologies have different risks and outputs.
- Battery / Energy Storage: buffers supply and demand.
- Water Extractor: collects raw water where available.
- Filtration Plant: converts raw water into usable water.
- Food Hydroponics: produces food using power and water.
- Waste Processing: handles waste and recovers selected materials.
- Transit Hub / Lift: connects elevations and sectors.
- Logistics Depot: improves storage and distribution.

### Industry and extraction
- Mining Rig: extracts minerals from deposits.
- Refinery: processes raw materials.
- Fabrication Plant: produces components.
- Advanced Materials Lab: produces high-tier materials.
- Recycling Center: recovers materials from waste.

### Research and defense
- Research Laboratory: generates research points.
- Engineering Center: unlocks infrastructure improvements.
- Sensor Array: reveals threats and points of interest.
- Perimeter Turret / Defense Platform: protects strategic locations.
- Shield / Barrier Generator: protects a sector or critical facility.
- Drone Bay: supports automated patrols and operations.

## Placement rules
- Buildings occupy defined footprints and require valid terrain/sector conditions.
- Show a clear placement ghost: green for valid, red for invalid, with reason text.
- Display footprint, construction cost, prerequisites, power demand, workforce demand, and output before confirmation.
- Support rotate-before-place where relevant.
- Avoid accidental placement; require a clear confirm action.
- Provide undo/cancel before construction begins.
- Buildings must connect to required networks where applicable.

## Upgrades
Buildings have multiple levels. Upgrades should visibly change their appearance, lighting, scale, or activity—not just increase a number. Upgrades may improve output, capacity, efficiency, resilience, or unlock a new function.

## Construction lifecycle
Planned → funded → under construction → operational → damaged/disabled → repaired or decommissioned. Communicate each state visually and in the building panel.

---

# 5. RESOURCE AND ECONOMY SIMULATION

Resources are the heart of the strategy. Show both current stock and production/consumption rates. A player must be able to understand why a resource is increasing or falling.

## Core resources
- Credits: general currency for construction, trade, and operations.
- Power: energy supply; critical for almost every advanced system.
- Water: essential for population, food, and industry.
- Food: sustains population and morale.
- Minerals: basic construction and industrial input.
- Components: processed materials for advanced construction.
- Research: unlocks technology.

## Advanced resources (later progression)
- Rare Elements: advanced technology and high-tier buildings.
- Data: intelligence, research, and specialized systems.
- Alloy: heavy construction and defense.

## Simulation requirements
- Every production building has input, output, staffing, and power requirements.
- Consumption scales with population and industrial activity.
- Storage has capacity limits.
- Distribution networks can create bottlenecks.
- Shortages have understandable consequences and warning time where reasonable.
- Surpluses can be traded, stored, or used for strategic stockpiles.
- Balancing must be tested; no resource should become irrelevant after the opening phase.

## Economy interface
A persistent compact top bar should show the most important resources, current amount, trend/rate, and warning state. Tapping a resource opens a detailed breakdown: sources, consumers, storage, trend history, and ways to improve supply.

---

# 6. POPULATION AND PERSONNEL

Citizens are not just a number. Population is the workforce and the reason the empire exists.

## Population needs
- Housing capacity.
- Food and clean water.
- Healthcare.
- Safety.
- Morale and recreation.
- Employment and access to services.

## Workforce
Buildings require workers. Assign workers by sector or building category. A shortage of skilled workers should reduce efficiency or prevent advanced facilities from operating.

## Population metrics
- Total population.
- Available workforce.
- Employment rate.
- Health.
- Morale.
- Housing capacity/occupancy.
- Population growth or decline.

## Specialists
Introduce a small set of specialist roles as progression advances: engineers, technicians, medics, security personnel, scientists, and logistics operators. Specialists can improve relevant buildings or operations. Keep the system understandable on mobile; avoid overwhelming micromanagement.

---

# 7. RESEARCH AND TECHNOLOGY

Research provides long-term goals and changes how the empire operates. Use a visually excellent technology tree with clear branches, prerequisites, costs, and unlock previews.

## Research branches
1. Power Systems — generation, storage, efficiency, alternative energy.
2. Infrastructure — stronger networks, transit, storage, construction efficiency.
3. Life Support — food, water, healthcare, population resilience.
4. Industrial Engineering — mining, refining, fabrication, automation.
5. Security — sensors, defenses, barriers, response capability.
6. Advanced Science — rare resources, experimental technology, late-game systems.

Research should unlock meaningful choices, not only incremental percentage bonuses. Some technologies should offer alternatives with trade-offs.

---

# 8. THREATS, EVENTS, AND DEFENSE

The world must create pressure without feeling unfair. Threats should be readable, explainable, and connected to player decisions.

## Threat types
- Structural instability: damage to tunnels or buildings.
- Power failures: overloads, damaged generators, network faults.
- Flooding: water intrusion in vulnerable sectors.
- Toxic or hazardous atmosphere: requires filtration and protective infrastructure.
- Equipment breakdowns: maintenance and spare parts matter.
- Rival faction incursions: intelligence, defense, and diplomacy matter.
- Internal unrest: shortages, low morale, poor living conditions.

## Events
Events arrive through a polished alert system. Each event should explain what happened, what is at risk, and the available choices. Choices should have consequences, costs, and sometimes delayed outcomes.

Examples:
- A mining collapse blocks a valuable deposit. Rescue workers or abandon the site?
- A neighboring faction requests a trade agreement. Accept, negotiate, or refuse?
- A power surge threatens the central grid. Divert energy or risk damage?
- A new cavern reveals a rare resource but contains an unknown hazard.
- A disease outbreak strains the medical network.

## Defense
- Sensor coverage and warning time.
- Security personnel and patrols.
- Turrets and automated defenses.
- Barriers and shield systems.
- Repair and emergency response teams.
- Sector defense rating and threat level.

Combat should remain strategic and mostly resolved through preparation, equipment, positioning, and resource commitment. Do not turn the game into a first-person shooter.

---

# 9. FACTIONS, DIPLOMACY, AND OPERATIONS

Introduce rival underground groups gradually. Each faction should have a distinct identity, territory, attitude, and strategic behavior.

Possible faction archetypes:
- The Directorate: disciplined, industrial, expansionist.
- The Free Settlements: decentralized, trade-focused, suspicious of centralized power.
- The Ashen Collective: survivalist, resource-poor, unpredictable.

Faction relationships: hostile, wary, neutral, cooperative, allied. The player can trade, negotiate, exchange intelligence, sign agreements, or conduct operations.

## Operations
Operations are strategic missions launched from a dedicated interface. Examples include scouting, supply recovery, sabotage, rescue, defense support, and diplomacy. Each operation has duration, risk, team requirements, cost, and possible outcomes. Resolve missions through a readable report with rewards, losses, and consequences.

---

# 10. PROGRESSION AND CAMPAIGN

The game should have a satisfying opening, a clear midgame, and ambitious late-game goals.

## Opening (first session)
- Start in a damaged but atmospheric command facility.
- Teach camera movement and selection naturally.
- Repair the power core.
- Secure water and food.
- Establish housing and basic industry.
- Reach a stable population and unlock the first neighboring sector.

The tutorial should be contextual and skippable after the player understands the basics. Do not bury the player in text.

## Midgame
- Connect multiple sectors.
- Build specialized production chains.
- Manage a growing workforce.
- Establish research and defense networks.
- Meet rival factions.
- Respond to more complex events.

## Late game
- Access rare materials and advanced technologies.
- Build massive infrastructure and high-density districts.
- Secure dangerous frontier sectors.
- Resolve faction conflicts and major story arcs.
- Complete a major endgame project: the Deep Core, a civilization-scale system that determines the future of the underground world.

## Replayability
- Configurable world seeds or sector layouts where feasible.
- Different starting conditions.
- Multiple strategic approaches.
- Optional challenges and achievements.
- Campaign milestones and sandbox mode after the core campaign is stable.

---

# 11. GAME MODES AND CONTENT SCOPE

## Initial release
- Single-player.
- Offline-first.
- One substantial campaign map with six planned sectors, with later sectors gated by progression.
- A sandbox/free-build mode only after the core campaign systems work.
- No multiplayer requirement for the first release.
- No mandatory account, server, or always-online connection.

## Monetization direction
Do not implement pay-to-win, energy timers, loot boxes, forced ads, or systems that make the game worse to encourage purchases. First build a complete, enjoyable game. If monetization is ever added, it should be transparent and non-disruptive; premium purchase or optional cosmetic content is preferable to manipulative mobile mechanics.

---

# 12. ANDROID UX AND ACCESSIBILITY

- Design for portrait or landscape only after a deliberate decision; recommended default is landscape for the full 3D city view.
- Support common Android aspect ratios and safe areas, including cutouts.
- Large, comfortable touch targets; no desktop-only hover interactions.
- UI text must remain readable on a typical phone.
- Important actions should be reachable with one or two taps.
- Use contextual panels rather than stacking many permanent windows.
- Include pause, speed controls, settings, save/load, and help.
- Provide adjustable music, sound effects, camera sensitivity, visual quality, and screen shake.
- Include color-independent status indicators and clear icon labels.
- Respect Android lifecycle events: pause safely, resume reliably, and preserve game state.

## Recommended orientation
Landscape. The strategic city view, resource bar, and contextual side panel benefit from the wider canvas. The layout must still adapt to smaller screens without tiny text.

---

# 13. AUDIO AND FEEDBACK

- A restrained, atmospheric electronic/industrial soundtrack.
- Subtle ambient cavern tone, ventilation, distant machinery, transit, and city activity.
- Distinct sound cues for construction, completion, alerts, shortages, research, and operations.
- Avoid repetitive, harsh notification sounds.
- UI transitions and feedback should feel responsive and premium.
- Every major action should provide clear visual feedback and, where appropriate, a subtle sound or haptic response.

---

# 14. TECHNICAL DIRECTION

## Suggested engine
Use **Unity 6 with URP (Universal Render Pipeline)** for the 3D Android game, subject to a short technical validation before committing. URP provides a practical route to attractive real-time 3D visuals on mobile. Use C# and a modular architecture.

If the developer environment or licensing constraints make Unity unsuitable, propose a technically justified alternative before changing engines. Do not silently switch to a basic native Android UI implementation; this is a 3D game.

## Architecture principles
- Separate simulation logic from rendering and UI.
- Data-driven buildings, resources, technologies, events, sectors, and factions.
- Use ScriptableObjects or equivalent data assets for definitions.
- Keep systems modular and testable.
- Avoid one giant GameManager class.
- Use clear interfaces/events for resource changes, building state, alerts, and progression.
- Deterministic simulation where practical so save/load and debugging are reliable.
- Pool frequently created objects and effects.
- Use level-of-detail, occlusion, culling, and controlled decorative activity.
- Use asynchronous loading for sector transitions where appropriate.

## Suggested systems/modules
- Bootstrap and scene flow.
- Save/load and versioned save data.
- World/sector manager.
- Camera controller and selection.
- Building placement and construction.
- Resource simulation and distribution.
- Population/workforce simulation.
- Research and progression.
- Events and threat simulation.
- Factions, diplomacy, and operations.
- UI navigation and presentation.
- Audio and feedback.
- Settings and device quality profiles.
- Analytics/debug overlay for development only; no user tracking without explicit product need and privacy review.

## Save system
- Local saves.
- Autosave at safe intervals and before major transitions.
- Manual save/load slots.
- Save schema versioning and migration strategy.
- Handle app termination and low-memory lifecycle events safely.
- Never lose the player's city because the app was backgrounded.

## Performance targets
- Target stable 30 FPS on supported mid-range Android devices; 60 FPS on capable devices.
- Offer Low / Medium / High visual profiles.
- Maintain responsive touch input and fast UI transitions.
- Profile real Android hardware early; do not rely only on editor performance.
- Limit dynamic shadow casters, overdraw, particle counts, and expensive post-processing on lower profiles.
- Use baked lighting where appropriate, selective real-time lighting, and carefully budgeted effects.
- Avoid excessive draw calls and uncontrolled numbers of animated citizens/vehicles.

## Technical acceptance
A build is not considered ready because it compiles. It must install, launch, run the core loop, save, resume, and remain responsive on a real Android device.

---

# 15. UI / SCREEN INVENTORY

1. Splash / studio identity.
2. Main menu: Continue, New Campaign, Load, Settings, Credits.
3. New campaign setup: starting scenario and difficulty.
4. Main city view: resource bar, city, primary navigation, alerts, selected-building panel.
5. Build catalog: category tabs, building cards, costs, requirements, preview.
6. Building details: level, output/input, staffing, condition, upgrade, repair, priorities.
7. Resource details: stock, capacity, production, consumption, trend.
8. Population overview: needs, workforce, housing, morale, health.
9. Research tree: branches, nodes, requirements, unlock previews.
10. Sector map: discovered, secured, connected, threatened, locked sectors.
11. Sector details: resources, hazards, infrastructure, expansion requirements.
12. Event modal: situation, options, consequences.
13. Operations screen: mission list, team, risk, cost, duration, outcome.
14. Faction diplomacy screen.
15. Notifications / event history.
16. Pause menu and settings.
17. Save/load screen.
18. Campaign milestones / victory progression.

Every screen must share the same design system. Do not let individual screens look like unrelated templates.

---

# 16. DESIGN SYSTEM AND PRESENTATION RULES

- Establish typography scale, spacing scale, icon language, panel styles, button states, alert states, and animation timings before building all screens.
- Use custom vector or high-quality raster icons; do not use emoji as final UI assets.
- Use consistent corner radii and borders; avoid excessive rounded-card mobile-app styling.
- Panels should feel like durable command equipment: dark surfaces, subtle material texture, precise dividers, controlled highlights.
- Avoid excessive glassmorphism and neon outlines. Use lighting and contrast with restraint.
- Use micro-animations for selection, tab changes, construction progress, resource alerts, and research unlocks.
- Provide clear pressed, selected, disabled, loading, success, and warning states.
- Avoid tiny text, dense tables, and information overload. Progressive disclosure is essential.

---

# 17. DEVELOPMENT PLAN — BUILD IN VERTICAL SLICES

Do not attempt to implement every feature in one enormous code-generation pass. Build a playable, visually coherent vertical slice first, then expand.

## Phase 0 — Project foundation
Deliver:
- Unity project configured for Android and URP.
- Landscape orientation and responsive UI baseline.
- Project folder structure and naming conventions.
- Git-ready project with documented setup.
- Rendering/performance test scene.
- Visual style guide and UI component kit.

Acceptance: project opens cleanly, Android build installs, target device launches the test scene, and the visual baseline is attractive.

## Phase 1 — Visual vertical slice
Deliver:
- One small but beautiful underground sector.
- Camera pan/zoom/rotate.
- A command building, housing, generator, water facility, food facility, and mine.
- Cohesive materials, lighting, environmental depth, and ambient motion.
- Main HUD and building selection panel.

Acceptance: a screenshot or short capture looks like a real premium game scene, not a prototype. This phase is a visual quality gate.

## Phase 2 — Core city simulation
Deliver:
- Resource production/consumption.
- Storage and capacity.
- Building placement and construction.
- Building upgrades and damage/repair state.
- Basic population, housing, and workforce.
- Pause and simulation speed controls.

Acceptance: the player can build a functioning settlement and understand the resource economy.

## Phase 3 — Progression
Deliver:
- Research tree.
- Sector unlocking and expansion.
- Resource discovery and production chains.
- Campaign objectives and milestone tracking.

Acceptance: the player has clear goals beyond endlessly placing buildings.

## Phase 4 — Events and strategy
Deliver:
- Threats and incidents.
- Defense systems.
- Faction introduction.
- Operations and event consequences.

Acceptance: decisions have meaningful consequences and threats can be anticipated and managed.

## Phase 5 — Content and polish
Deliver:
- Additional sectors and building variants.
- Audio, animation, VFX, transitions.
- Tutorial and onboarding.
- Accessibility and quality settings.
- Save/load hardening.
- Performance and device compatibility pass.

Acceptance: complete campaign loop, robust saves, polished UI, and stable performance.

## Phase 6 — Release readiness
Deliver:
- Android release build and signing configuration.
- App icon, splash screen, store screenshots, privacy disclosures as applicable.
- Device testing matrix.
- Crash and save-corruption testing.
- Final visual QA and gameplay balance.

Acceptance: release candidate installs and plays reliably on supported devices.

---

# 18. FIRST PLAYABLE BUILD — STRICT PRIORITY

The first playable milestone should contain only what is needed to prove the game:

1. One underground sector with a strong visual identity.
2. Camera controls and selection.
3. Six functional buildings: Command, Generator, Water Extractor, Filtration, Hydroponics, Housing.
4. Credits, power, water, food, minerals, and population.
5. Construction costs and production/consumption rates.
6. Basic building upgrades.
7. One clear objective: stabilize the outpost and reach the population target.
8. Autosave and manual save.
9. A polished main HUD and contextual building panel.
10. A real Android installable build.

Do not start with multiplayer, online accounts, procedural megaworld generation, complex combat, or dozens of unfinished systems. Prove the visual quality and core loop first.

---

# 19. QUALITY ASSURANCE CHECKLIST

## Visual QA
- Does the city look compelling at gameplay zoom?
- Are buildings distinct and readable?
- Does lighting create depth without hiding information?
- Are textures sharp at intended camera distances?
- Are UI fonts readable on a phone?
- Are icons consistent and professionally finished?
- Do animations feel smooth and restrained?
- Are all screens visually coherent?

## Gameplay QA
- Can a new player understand the first objective?
- Can the player identify why a resource is declining?
- Can the player recover from an early mistake?
- Are construction costs and prerequisites clear?
- Do upgrades create visible and strategic benefits?
- Are events fair and understandable?
- Does expansion introduce interesting decisions?

## Android QA
- Cold launch and warm resume.
- Background/foreground transitions.
- Incoming call or system interruption.
- Low-memory behavior.
- Save/load after force-close.
- Touch accuracy across screen sizes.
- Thermal and battery behavior during extended play.
- Low/Medium/High graphics profiles.

---

# 20. GEMINI — COPY-AND-PASTE MASTER INSTRUCTIONS

You are the lead game director, senior Unity engineer, technical artist, UI/UX designer, and Android performance engineer for **GRIDLOCK — UNDERGROUND EMPIRE**, a premium 3D strategy and underground civilization-building game for Android, developed by xCONFLiCTiONx Studios.

Read this entire specification and inspect every supplied visual reference image before writing implementation code. Treat the images as the visual target for atmosphere, world scale, lighting, architecture, interface density, and overall production ambition.

**VISUAL QUALITY IS A FIRST-CLASS REQUIREMENT.** I do not want a generic mobile game, a basic management app disguised as a game, primitive cubes, flat colors, default engine UI, placeholder icons, or a technically functional but unattractive result. The game must look exceptionally good. Prioritize a coherent premium art direction, convincing 3D environments, beautiful lighting, detailed architecture, polished materials, custom UI, excellent typography, smooth transitions, and carefully designed visual feedback.

Do not sacrifice visual quality to rush through feature count. Build a smaller, beautiful, fully playable vertical slice before expanding. The first city sector must be impressive enough to communicate the ambition of the finished game.

## Your working rules
1. First inspect the project and report the current state. Do not overwrite or restructure existing work without understanding it.
2. Confirm the engine/toolchain and Android build path. The proposed baseline is Unity 6 + URP + C#. If unavailable or unsuitable, explain why and propose an alternative before changing direction.
3. Convert this specification into a practical implementation plan, folder structure, scene plan, data model, and milestone checklist.
4. Identify missing assets honestly. Do not pretend a placeholder is final art. Use coherent temporary assets only when necessary, and document their replacement requirements.
5. Implement modular systems. Do not put the entire game in one manager script. Keep simulation, presentation, UI, save data, and content definitions separated.
6. Make the project compile and run after each meaningful milestone. Fix errors before moving on.
7. Test on an actual Android device early. Editor success is not Android validation.
8. Preserve performance. Use mobile-aware rendering, pooling, culling, LOD, sensible lighting budgets, and quality profiles.
9. Make all important UI elements touch-friendly and readable in landscape orientation.
10. Include functional save/load and safe lifecycle handling from the beginning.
11. Do not add online accounts, multiplayer, ads, in-app purchases, or analytics to the initial build.
12. Never silently omit a requested system. If a feature is deferred, record it in the backlog with its reason and dependencies.
13. Keep a concise `PROJECT_STATUS.md` updated with completed work, current blockers, build/test results, and the next concrete task.
14. Create or update `ART_DIRECTION.md`, `ARCHITECTURE.md`, and `IMPLEMENTATION_PLAN.md` so future Gemini sessions can continue consistently.
15. Use original branding and assets for GRIDLOCK. Do not copy existing games or use unlicensed third-party assets.

## Start here
Before coding, provide:
- A concise assessment of the existing project and available environment.
- The recommended technical architecture.
- A milestone plan for the first playable vertical slice.
- The art asset list required for that slice.
- The exact Android build and device-test procedure.

Then begin Phase 0 and Phase 1. Do not attempt the entire game in one pass. The first deliverable is a beautiful, working underground city scene with camera controls, six representative buildings, a polished HUD, and an installable Android build. Show screenshots from the actual running project at each visual milestone.

**The standard is simple: GRIDLOCK should look like a serious, premium science-fiction strategy game—not a student project.**

---

# 21. DEFINITION OF DONE

GRIDLOCK is not complete because a menu opens or a build compiles. A milestone is complete only when its features work, its presentation meets the visual direction, it has been tested, and its limitations are documented.

The finished game should make the player feel that they are governing a living, growing civilization in a vast hidden world. The city should be worth looking at even when the player is not interacting with it. Every system should reinforce the fantasy of building, managing, expanding, and surviving beneath the surface.

**GRIDLOCK — UNDERGROUND EMPIRE**  
**BUILD. MANAGE. EXPAND. SURVIVE.**  
**xCONFLiCTiONx Studios**
