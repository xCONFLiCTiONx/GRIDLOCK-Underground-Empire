class_name SectorRenderer
extends Node3D

## GRIDLOCK 2.0 — Gothic-Cyberpunk Subterranean Megacity 3D Renderer.
## Renders 5 distinct sector biomes, skyline megatowers, arterial viaducts,
## PBR-enhanced .glb facilities, Shield Domes, and live 3D Raider Drone vs Turret combat!

var world_env: WorldEnvironment
var key_light: DirectionalLight3D
var rim_light: DirectionalLight3D
var core_light: OmniLight3D
var abyss_light: OmniLight3D

var _dust_particles: GPUParticles3D
var _command_halo: MeshInstance3D
var _command_halo_2: MeshInstance3D
var _selection_ring: MeshInstance3D
var _shield_dome: MeshInstance3D
var _ghost_root: Node3D
var _raid_root: Node3D

var _conduit_mat: ShaderMaterial
var _beam_mat: ShaderMaterial
var _shaft_mat: ShaderMaterial
var _abyss_strip_mat: StandardMaterial3D
var _core_rim_mat: StandardMaterial3D

var _pad_markers: Dictionary = {}       # pad_id -> Node3D
var _building_nodes: Dictionary = {}    # pad_id -> Node3D
var _model_cache: Dictionary = {}       # model_path -> PackedScene

# Live Raid Combat visuals
var _raider_drones: Array[Dictionary] = []
var _laser_beams: Array[Dictionary] = []
var _laser_cooldown: float = 0.0

# Shared 2.0 PBR textures & shaders
var _tex_obs_alb: Texture2D
var _tex_obs_nrm: Texture2D
var _tex_obs_rgh: Texture2D
var _tex_win_alb: Texture2D
var _tex_win_emi: Texture2D
var _tex_win_nrm: Texture2D
var _tex_deck_alb: Texture2D
var _tex_deck_nrm: Texture2D
var _tex_deck_emi: Texture2D
var _tex_rock_alb: Texture2D
var _tex_rock_nrm: Texture2D

var _sh_conduit: Shader
var _sh_beam: Shader
var _sh_shaft: Shader
var _sh_ghost: Shader
var _sh_shield: Shader


func _ready() -> void:
	_load_shared_resources()
	_build_environment_and_lights()
	_build_cavern_architecture()
	_build_pads_and_conduits()
	_build_ambient_particles()
	_build_selection_and_ghost_nodes()

	_raid_root = Node3D.new()
	_raid_root.name = "RaidCombatRoot"
	add_child(_raid_root)

	var traffic := AmbientTraffic.new()
	traffic.name = "AmbientTraffic"
	add_child(traffic)

	GameState.sim.building_placed.connect(_on_building_placed)
	GameState.sim.building_updated.connect(_on_building_updated)
	GameState.sim.building_removed.connect(_on_building_removed)
	GameState.sim.sector_changed.connect(_on_sector_changed)
	GameState.sim.raid_started.connect(_on_raid_started)
	GameState.sim.raid_resolved.connect(_on_raid_resolved)
	GameState.selection_changed.connect(_on_selection_changed)
	GameState.build_mode_changed.connect(_on_build_mode_changed)
	GameState.quality_changed.connect(_apply_quality_profile)
	GameState.world_reloaded.connect(_on_world_reloaded)

	_apply_sector_biome(GameState.sim.active_sector_id)
	rebuild_all_buildings()
	_apply_quality_profile(GameState.quality_profile)


func _process(delta: float) -> void:
	if _command_halo != null:
		_command_halo.rotate_y(delta * 0.65)
	if _command_halo_2 != null:
		_command_halo_2.rotate_y(-delta * 0.42)
	if _selection_ring != null and _selection_ring.visible:
		_selection_ring.rotate_y(delta * 1.1)
		var pulse := 1.0 + 0.05 * sin(Time.get_ticks_msec() * 0.006)
		_selection_ring.scale = Vector3(pulse, 1.0, pulse)

	# Smooth construction rise animation
	var bmap := GameState.sim.get_active_buildings()
	for pad_id in _building_nodes:
		if not bmap.has(pad_id):
			continue
		var b: BuildingInstance = bmap[pad_id]
		var node: Node3D = _building_nodes[pad_id]
		if b.state == BuildingInstance.State.UNDER_CONSTRUCTION:
			var prog := clampf(b.construction_progress, 0.08, 1.0)
			node.scale = Vector3(1.0, prog, 1.0)

	# Animate live Raid Drones & Turret Laser Fire!
	if not _raider_drones.is_empty():
		_update_raid_combat(delta)


func _load_shared_resources() -> void:
	_tex_obs_alb = load("res://assets/textures/obsidian_albedo.png")
	_tex_obs_nrm = load("res://assets/textures/obsidian_normal.png")
	_tex_obs_rgh = load("res://assets/textures/obsidian_roughness.png")
	_tex_win_alb = load("res://assets/textures/megacity_windows_albedo.png")
	_tex_win_emi = load("res://assets/textures/megacity_windows_emissive.png")
	_tex_win_nrm = load("res://assets/textures/megacity_windows_normal.png")
	_tex_deck_alb = load("res://assets/textures/viaduct_deck_albedo.png")
	_tex_deck_nrm = load("res://assets/textures/viaduct_deck_normal.png")
	_tex_deck_emi = load("res://assets/textures/viaduct_deck_emissive.png")
	_tex_rock_alb = load("res://assets/textures/cavern_basalt_albedo.png")
	_tex_rock_nrm = load("res://assets/textures/cavern_basalt_normal.png")

	_sh_conduit = load("res://assets/shaders/arterial_conduit.gdshader")
	_sh_beam = load("res://assets/shaders/reactor_beam.gdshader")
	_sh_shaft = load("res://assets/shaders/cavern_shaft.gdshader")
	_sh_ghost = load("res://assets/shaders/holo_ghost.gdshader")
	_sh_shield = load("res://assets/shaders/shield_dome.gdshader")


func _build_environment_and_lights() -> void:
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.08, 0.05, 0.07)
	sky_mat.sky_horizon_color = Color(0.16, 0.08, 0.07)
	sky_mat.ground_horizon_color = Color(0.18, 0.08, 0.04)
	sky_mat.ground_bottom_color = Color(0.08, 0.03, 0.02)
	sky_mat.sky_energy_multiplier = 1.2
	sky.sky_material = sky_mat

	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.045, 0.028, 0.032)
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.85
	env.ambient_light_color = Color(0.38, 0.28, 0.30)
	env.ambient_light_energy = 1.24
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY

	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.12
	env.tonemap_white = 8.0

	env.glow_enabled = true
	env.glow_intensity = 0.78
	env.glow_strength = 0.96
	env.glow_bloom = 0.30
	env.glow_hdr_threshold = 1.0
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.set_glow_level(1, 0.55)
	env.set_glow_level(2, 0.95)
	env.set_glow_level(3, 0.70)

	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = Color(0.14, 0.065, 0.055)
	env.fog_light_energy = 1.05
	env.fog_density = 0.0095
	env.fog_height = -5.0
	env.fog_height_density = 0.22

	world_env = WorldEnvironment.new()
	world_env.name = "WorldEnvironment"
	world_env.environment = env
	add_child(world_env)

	key_light = DirectionalLight3D.new()
	key_light.name = "CavernApertureKey"
	key_light.light_color = Color(0.88, 0.82, 0.96)
	key_light.light_energy = 1.55
	key_light.shadow_enabled = true
	key_light.shadow_bias = 0.04
	key_light.directional_shadow_max_distance = 80.0
	key_light.rotation_degrees = Vector3(-50.0, 34.0, 0.0)
	add_child(key_light)

	rim_light = DirectionalLight3D.new()
	rim_light.name = "FoundryMoltenRim"
	rim_light.light_color = Color(1.0, 0.45, 0.14)
	rim_light.light_energy = 0.92
	rim_light.shadow_enabled = false
	rim_light.rotation_degrees = Vector3(-22.0, -140.0, 0.0)
	add_child(rim_light)

	core_light = _add_accent_light("CitadelCoreLight", Vector3(0.0, 7.5, 0.0), Color(1.0, 0.22, 0.18), 3.0, 26.0)
	abyss_light = _add_accent_light("AbyssMoltenLight", Vector3(0.0, -8.0, 0.0), Color(1.0, 0.36, 0.08), 3.2, 34.0)
	_add_accent_light("StreetWarmEast", Vector3(11.0, 4.2, 5.0), Color(1.0, 0.58, 0.16), 2.2, 20.0)
	_add_accent_light("StreetWarmWest", Vector3(-11.0, 4.2, -5.0), Color(0.18, 0.78, 1.0), 1.9, 20.0)


func _add_accent_light(lname: String, pos: Vector3, col: Color, energy: float, rng: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.name = lname
	l.position = pos
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng
	l.omni_attenuation = 1.4
	l.shadow_enabled = false
	add_child(l)
	return l


func _make_deck_material(uv_scale: Vector3) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = _tex_deck_alb
	m.normal_enabled = true
	m.normal_texture = _tex_deck_nrm
	m.normal_scale = 1.3
	m.emission_enabled = true
	m.emission = Color.WHITE
	m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	m.emission_texture = _tex_deck_emi
	m.emission_energy_multiplier = 2.4
	m.metallic = 0.52
	m.roughness = 0.46
	m.uv1_scale = uv_scale
	m.uv1_triplanar = true
	return m


func _make_rock_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = _tex_rock_alb
	m.normal_enabled = true
	m.normal_texture = _tex_rock_nrm
	m.normal_scale = 2.0
	m.metallic = 0.10
	m.roughness = 0.88
	m.uv1_scale = Vector3(0.16, 0.16, 0.16)
	m.uv1_triplanar = true
	return m


func _build_cavern_architecture() -> void:
	var env_root := Node3D.new()
	env_root.name = "CavernArchitecture"
	add_child(env_root)

	var deck_mat := _make_deck_material(Vector3(0.24, 0.24, 0.24))
	var obs_mat := StandardMaterial3D.new()
	obs_mat.albedo_texture = _tex_obs_alb
	obs_mat.normal_enabled = true
	obs_mat.normal_texture = _tex_obs_nrm
	obs_mat.roughness_texture = _tex_obs_rgh
	obs_mat.metallic = 0.74
	obs_mat.roughness = 0.38
	obs_mat.uv1_scale = Vector3(0.38, 0.38, 0.38)
	obs_mat.uv1_triplanar = true

	var rock_mat := _make_rock_material()

	# 1. Central Raised Obsidian Citadel Plinth (y = 1.05)
	var core_plinth := _create_cylinder(5.2, 5.9, 1.5, 8, deck_mat)
	core_plinth.position = Vector3(0.0, 0.30, 0.0)
	core_plinth.rotation_degrees.y = 22.5
	env_root.add_child(core_plinth)

	_core_rim_mat = StandardMaterial3D.new()
	_core_rim_mat.albedo_color = Color(1.0, 0.20, 0.22)
	_core_rim_mat.emission_enabled = true
	_core_rim_mat.emission = Color(1.0, 0.18, 0.20)
	_core_rim_mat.emission_energy_multiplier = 2.4
	var core_rim := _create_cylinder(5.38, 5.48, 0.18, 8, _core_rim_mat)
	core_rim.position = Vector3(0.0, 0.90, 0.0)
	core_rim.rotation_degrees.y = 22.5
	env_root.add_child(core_rim)

	# 2. Main Inner Arterial Plaza (Squared-off Industrial Megastructure Platform, NOT a plain octagon)
	var inner_slab := MeshInstance3D.new()
	var inner_box := BoxMesh.new()
	inner_box.size = Vector3(24.5, 1.8, 24.5)
	inner_slab.mesh = inner_box
	inner_slab.material_override = deck_mat
	inner_slab.position = Vector3(0.0, -0.60, 0.0)
	env_root.add_child(inner_slab)

	var under_frame := MeshInstance3D.new()
	var uf_box := BoxMesh.new()
	uf_box.size = Vector3(21.0, 6.8, 21.0)
	under_frame.mesh = uf_box
	under_frame.material_override = obs_mat
	under_frame.position = Vector3(0.0, -4.9, 0.0)
	env_root.add_child(under_frame)

	# Illuminated streetlamp pylons ringing the inner plaza
	var lamp_mat := StandardMaterial3D.new()
	lamp_mat.albedo_color = Color(1.0, 0.62, 0.16)
	lamp_mat.emission_enabled = true
	lamp_mat.emission = Color(1.0, 0.56, 0.12)
	lamp_mat.emission_energy_multiplier = 3.0
	for sx in [-11.8, 11.8]:
		for sz in [-11.8, -4.5, 4.5, 11.8]:
			var pole := _create_cylinder(0.10, 0.14, 2.2, 6, obs_mat)
			pole.position = Vector3(sx, 1.3, sz)
			env_root.add_child(pole)
			var bulb := MeshInstance3D.new()
			var bm := BoxMesh.new()
			bm.size = Vector3(0.32, 0.18, 0.32)
			bulb.mesh = bm
			bulb.material_override = lamp_mat
			bulb.position = Vector3(sx, 2.45, sz)
			env_root.add_child(bulb)

	# 3. Elevated Viaduct Bridges & 6 Outer Bastion Piers
	for p in SectorData.PADS:
		if int(p["tier"]) != 2:
			continue
		var pos: Vector3 = p["pos"]
		var pier := MeshInstance3D.new()
		var pm := BoxMesh.new()
		pm.size = Vector3(6.2, 1.5, 6.2)
		pier.mesh = pm
		pier.material_override = deck_mat
		pier.position = pos + Vector3(0.0, -0.75, 0.0)
		pier.rotation_degrees.y = float(p["rot_y"])
		env_root.add_child(pier)

		var leg := _create_cylinder(1.5, 2.0, 12.0, 6, obs_mat)
		leg.position = pos + Vector3(0.0, -7.2, 0.0)
		env_root.add_child(leg)

		# Viaduct bridge connecting outer pier back to inner plaza
		var start_v := pos.normalized() * 11.5 + Vector3(0.0, -0.35, 0.0)
		var end_v := pos + Vector3(0.0, -0.35, 0.0)
		var diff := end_v - start_v
		var br := MeshInstance3D.new()
		var brm := BoxMesh.new()
		brm.size = Vector3(3.2, 0.65, diff.length())
		br.mesh = brm
		br.material_override = obs_mat
		br.look_at_from_position((start_v + end_v) * 0.5, end_v, Vector3.UP)
		env_root.add_child(br)

	# 4. Deep Subterranean Abyss Floor with Biome-Tinted Molten/Aquifer/Crystal Channels
	var abyss := MeshInstance3D.new()
	var ab_mesh := PlaneMesh.new()
	ab_mesh.size = Vector2(180.0, 180.0)
	abyss.mesh = ab_mesh
	abyss.material_override = rock_mat
	abyss.position = Vector3(0.0, -12.0, 0.0)
	env_root.add_child(abyss)

	_abyss_strip_mat = StandardMaterial3D.new()
	_abyss_strip_mat.albedo_color = Color(1.0, 0.36, 0.08)
	_abyss_strip_mat.emission_enabled = true
	_abyss_strip_mat.emission = Color(1.0, 0.34, 0.08)
	_abyss_strip_mat.emission_energy_multiplier = 3.0
	for i in range(14):
		var a := float(i) * TAU / 14.0 + 0.2
		var strip := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(8.5, 0.28, 1.2)
		strip.mesh = sm
		strip.material_override = _abyss_strip_mat
		strip.position = Vector3(cos(a) * 23.0, -11.4, sin(a) * 23.0)
		strip.rotation.y = -a
		env_root.add_child(strip)

	# 5. MASSIVE MEGACITY SKYLINE RING + BASALT CAVERN CLIFFS (Makes the city look HUGE!)
	var skyline_scene := load("res://assets/models/skyline_spire.glb") as PackedScene
	var rng := RandomNumberGenerator.new()
	rng.seed = 8801
	if skyline_scene != null:
		for i in range(14):
			var ang := float(i) * TAU / 14.0 + rng.randf_range(-0.08, 0.08)
			var dist := rng.randf_range(29.0, 36.0)
			var sp := skyline_scene.instantiate() as Node3D
			sp.position = Vector3(cos(ang) * dist, -11.8, sin(ang) * dist)
			sp.rotation.y = -ang + rng.randf_range(-0.4, 0.4)
			var sc := rng.randf_range(0.95, 1.55)
			sp.scale = Vector3(sc, sc * rng.randf_range(0.95, 1.45), sc)
			_enhance_glb_materials(sp)
			env_root.add_child(sp)

	for i in range(16):
		var ang := float(i) * TAU / 16.0
		var dist := rng.randf_range(40.0, 48.0)
		var h := rng.randf_range(34.0, 52.0)
		var rad := rng.randf_range(7.5, 12.0)
		var cliff := _create_cylinder(rad * 0.65, rad * 1.15, h, 6, rock_mat)
		cliff.position = Vector3(cos(ang) * dist, h * 0.35 - 12.0, sin(ang) * dist)
		cliff.rotation.y = rng.randf_range(0.0, TAU)
		env_root.add_child(cliff)

	# 6. Central Crimson/Biome Reactor Beam & Dual Counter-Rotating Crown Halos
	var beam := MeshInstance3D.new()
	var bm_cyl := CylinderMesh.new()
	bm_cyl.top_radius = 1.25
	bm_cyl.bottom_radius = 0.65
	bm_cyl.height = 26.0
	bm_cyl.radial_segments = 16
	beam.mesh = bm_cyl
	_beam_mat = ShaderMaterial.new()
	_beam_mat.shader = _sh_beam
	beam.material_override = _beam_mat
	beam.position = Vector3(0.0, 17.5, 0.0)
	env_root.add_child(beam)

	_command_halo = MeshInstance3D.new()
	var h1 := TorusMesh.new()
	h1.inner_radius = 2.15
	h1.outer_radius = 2.38
	h1.rings = 24
	_command_halo.mesh = h1
	_command_halo.material_override = _core_rim_mat
	_command_halo.position = Vector3(0.0, 10.6, 0.0)
	env_root.add_child(_command_halo)

	_command_halo_2 = MeshInstance3D.new()
	var h2 := TorusMesh.new()
	h2.inner_radius = 2.85
	h2.outer_radius = 3.00
	h2.rings = 24
	_command_halo_2.mesh = h2
	_command_halo_2.material_override = _abyss_strip_mat
	_command_halo_2.position = Vector3(0.0, 9.8, 0.0)
	env_root.add_child(_command_halo_2)

	# 7. Dramatic Cavern Ceiling Surface-Aperture God Rays
	_shaft_mat = ShaderMaterial.new()
	_shaft_mat.shader = _sh_shaft
	for sp in [Vector3(-7.0, 15.0, -9.0), Vector3(10.0, 16.0, -6.0), Vector3(0.0, 17.0, 5.0)]:
		var shaft := MeshInstance3D.new()
		var sc := CylinderMesh.new()
		sc.top_radius = 2.8
		sc.bottom_radius = 7.2
		sc.height = 34.0
		sc.radial_segments = 14
		shaft.mesh = sc
		shaft.material_override = _shaft_mat
		shaft.position = sp
		shaft.rotation_degrees = Vector3(14.0, 0.0, -10.0)
		env_root.add_child(shaft)

	# 8. Sector Shield Dome (visible whenever a Shield Spire is online in this sector)
	_shield_dome = MeshInstance3D.new()
	var smesh := SphereMesh.new()
	smesh.radius = 22.5
	smesh.height = 28.0
	smesh.radial_segments = 28
	smesh.rings = 14
	_shield_dome.mesh = smesh
	var shmat := ShaderMaterial.new()
	shmat.shader = _sh_shield
	_shield_dome.material_override = shmat
	_shield_dome.position = Vector3(0.0, 1.0, 0.0)
	_shield_dome.visible = false
	env_root.add_child(_shield_dome)


func _build_pads_and_conduits() -> void:
	var pads_root := Node3D.new()
	pads_root.name = "BuildPads"
	add_child(pads_root)

	_conduit_mat = ShaderMaterial.new()
	_conduit_mat.shader = _sh_conduit

	var pad_idle_mat := StandardMaterial3D.new()
	pad_idle_mat.albedo_color = Color(1.0, 0.54, 0.12)
	pad_idle_mat.emission_enabled = true
	pad_idle_mat.emission = Color(1.0, 0.50, 0.10)
	pad_idle_mat.emission_energy_multiplier = 2.0

	for p in SectorData.PADS:
		var pad_id: String = p["id"]
		var pos: Vector3 = p["pos"]

		if pad_id != "pad_core":
			var start_v := Vector3(0.0, 0.34, 0.0)
			var end_v := Vector3(pos.x, maxf(pos.y, 0.30) + 0.03, pos.z)
			var diff := end_v - start_v
			var conduit := MeshInstance3D.new()
			var cm := BoxMesh.new()
			cm.size = Vector3(0.32, 0.06, diff.length())
			conduit.mesh = cm
			conduit.material_override = _conduit_mat
			conduit.look_at_from_position((start_v + end_v) * 0.5, end_v, Vector3.UP)
			pads_root.add_child(conduit)

		var body := StaticBody3D.new()
		body.name = "PadCollider_%s" % pad_id
		body.position = pos
		body.set_meta("pad_id", pad_id)
		var col := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(5.8, 6.2, 5.8) if pad_id == "pad_core" else Vector3(5.0, 4.2, 5.0)
		col.shape = box
		col.position = Vector3(0.0, 1.8, 0.0)
		body.add_child(col)
		pads_root.add_child(body)

		if pad_id != "pad_core":
			var marker := Node3D.new()
			marker.name = "PadMarker_%s" % pad_id
			marker.position = pos + Vector3(0.0, 0.06, 0.0)
			marker.rotation_degrees.y = float(p["rot_y"])
			for cx in [-2.05, 2.05]:
				for cz in [-2.05, 2.05]:
					var post := MeshInstance3D.new()
					var pm := BoxMesh.new()
					pm.size = Vector3(0.60, 0.10, 0.16)
					post.mesh = pm
					post.material_override = pad_idle_mat
					post.position = Vector3(cx * 0.85, 0.0, cz)
					marker.add_child(post)

					var post2 := MeshInstance3D.new()
					var pm2 := BoxMesh.new()
					pm2.size = Vector3(0.16, 0.10, 0.60)
					post2.mesh = pm2
					post2.material_override = pad_idle_mat
					post2.position = Vector3(cx, 0.0, cz * 0.85)
					marker.add_child(post2)
			pads_root.add_child(marker)
			_pad_markers[pad_id] = marker


func _build_ambient_particles() -> void:
	_dust_particles = GPUParticles3D.new()
	_dust_particles.name = "CavernEmberParticles"
	_dust_particles.amount = 120
	_dust_particles.lifetime = 7.5
	_dust_particles.position = Vector3(0.0, 1.5, 0.0)

	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = Vector3(24.0, 8.0, 24.0)
	proc.direction = Vector3(0.1, 1.0, 0.0)
	proc.spread = 32.0
	proc.initial_velocity_min = 0.45
	proc.initial_velocity_max = 1.1
	proc.gravity = Vector3(0.0, 0.12, 0.0)
	proc.scale_min = 0.06
	proc.scale_max = 0.15
	proc.color = Color(1.0, 0.58, 0.22, 0.65)
	_dust_particles.process_material = proc

	var quad := QuadMesh.new()
	quad.size = Vector2(0.09, 0.09)
	var pmat := StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.albedo_color = Color(1.0, 0.60, 0.22, 0.45)
	pmat.emission_enabled = true
	pmat.emission = Color(1.0, 0.48, 0.14)
	pmat.emission_energy_multiplier = 1.5
	quad.material = pmat
	_dust_particles.draw_pass_1 = quad
	add_child(_dust_particles)


func _build_selection_and_ghost_nodes() -> void:
	_selection_ring = MeshInstance3D.new()
	_selection_ring.name = "SelectionRing"
	var torus := TorusMesh.new()
	torus.inner_radius = 2.7
	torus.outer_radius = 2.96
	torus.rings = 32
	_selection_ring.mesh = torus
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(1.0, 0.58, 0.12)
	smat.emission_enabled = true
	smat.emission = Color(1.0, 0.56, 0.10)
	smat.emission_energy_multiplier = 3.4
	_selection_ring.material_override = smat
	_selection_ring.visible = false
	add_child(_selection_ring)

	_ghost_root = Node3D.new()
	_ghost_root.name = "PlacementGhostRoot"
	_ghost_root.visible = false
	add_child(_ghost_root)


func _apply_sector_biome(sector_id: String) -> void:
	var sdata := SectorData.get_sector(sector_id)
	var b: Dictionary = sdata["biome"]
	var env := world_env.environment
	env.background_color = b["bg_color"]
	env.fog_light_color = b["fog_color"]
	key_light.light_color = b["key_color"]
	rim_light.light_color = b["rim_color"]
	core_light.light_color = b["core_light"]
	abyss_light.light_color = b["abyss_glow"]

	if _conduit_mat != null:
		_conduit_mat.set_shader_parameter("primary_color", b["conduit_primary"])
		_conduit_mat.set_shader_parameter("pulse_color", b["conduit_pulse"])
	if _beam_mat != null:
		_beam_mat.set_shader_parameter("beam_color", b["core_light"])
	if _shaft_mat != null:
		_shaft_mat.set_shader_parameter("shaft_color", b["shaft_color"])
	if _abyss_strip_mat != null:
		_abyss_strip_mat.albedo_color = b["abyss_glow"]
		_abyss_strip_mat.emission = b["abyss_glow"]
	if _core_rim_mat != null:
		_core_rim_mat.albedo_color = b["core_light"]
		_core_rim_mat.emission = b["core_light"]


func _on_sector_changed(sector_id: String) -> void:
	_apply_sector_biome(sector_id)
	rebuild_all_buildings()


func _on_world_reloaded() -> void:
	_clear_raid_visuals()
	_apply_sector_biome(GameState.sim.active_sector_id)
	rebuild_all_buildings()


func rebuild_all_buildings() -> void:
	for pid in _building_nodes:
		var n: Node3D = _building_nodes[pid]
		if is_instance_valid(n):
			n.queue_free()
	_building_nodes.clear()

	for pid in _pad_markers:
		(_pad_markers[pid] as Node3D).visible = true

	var has_shield := false
	var bmap := GameState.sim.get_active_buildings()
	for pid in bmap:
		var b: BuildingInstance = bmap[pid]
		if b.type_id == "shield_spire" and b.is_active():
			has_shield = true
		_spawn_building_visual(b)

	if _shield_dome != null:
		_shield_dome.visible = has_shield


func _on_building_placed(sector_id: String, b: BuildingInstance) -> void:
	if sector_id == GameState.sim.active_sector_id:
		_spawn_building_visual(b)
		_refresh_shield_dome()


func _on_building_updated(sector_id: String, b: BuildingInstance) -> void:
	if sector_id == GameState.sim.active_sector_id:
		_spawn_building_visual(b)
		_refresh_shield_dome()


func _on_building_removed(sector_id: String, pad_id: String) -> void:
	if sector_id != GameState.sim.active_sector_id:
		return
	if _building_nodes.has(pad_id):
		var n: Node3D = _building_nodes[pad_id]
		if is_instance_valid(n):
			n.queue_free()
		_building_nodes.erase(pad_id)
	if _pad_markers.has(pad_id):
		(_pad_markers[pad_id] as Node3D).visible = true
	_refresh_shield_dome()


func _refresh_shield_dome() -> void:
	if _shield_dome == null:
		return
	var has_shield := false
	for pid in GameState.sim.get_active_buildings():
		var b: BuildingInstance = GameState.sim.get_active_buildings()[pid]
		if b.type_id == "shield_spire" and b.is_active():
			has_shield = true
			break
	_shield_dome.visible = has_shield


func _spawn_building_visual(b: BuildingInstance) -> void:
	if _building_nodes.has(b.pad_id):
		var old: Node3D = _building_nodes[b.pad_id]
		if is_instance_valid(old):
			old.queue_free()
		_building_nodes.erase(b.pad_id)

	var pad := SectorData.get_pad(b.pad_id)
	if pad.is_empty():
		return
	var def := b.get_def()
	var path: String = str(def.get("model_path", ""))
	if not _model_cache.has(path):
		_model_cache[path] = load(path)
	var scene: PackedScene = _model_cache[path]
	if scene == null:
		return

	var inst := scene.instantiate() as Node3D
	inst.position = pad["pos"]
	inst.rotation_degrees.y = float(pad["rot_y"])

	var lvl_y := 1.0 + float(b.level - 1) * 0.11
	var lvl_xz := 1.0 + float(b.level - 1) * 0.035
	inst.scale = Vector3(lvl_xz, lvl_y, lvl_xz)

	var is_damaged := b.health < 99.0
	_enhance_glb_materials(inst, b.level, b.state == BuildingInstance.State.LOW_POWER, is_damaged)

	# Upgrade / Overclock / Damage Halo Collar
	if b.level >= 2 or b.overclocked or is_damaged:
		var badge := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 2.25 if b.type_id != "citadel_core" else 3.45
		tm.outer_radius = tm.inner_radius + 0.13
		tm.rings = 24
		badge.mesh = tm
		var bmat := StandardMaterial3D.new()
		var acc: Color = Color(1.0, 0.15, 0.15) if is_damaged else (Color(1.0, 0.78, 0.16) if b.overclocked else def.get("accent_color", Color(1.0, 0.56, 0.12)))
		bmat.albedo_color = acc
		bmat.emission_enabled = true
		bmat.emission = acc
		bmat.emission_energy_multiplier = 2.6 + float(b.level) * 0.55
		badge.material_override = bmat
		badge.position = Vector3(0.0, 0.38, 0.0)
		inst.add_child(badge)

	add_child(inst)
	_building_nodes[b.pad_id] = inst

	if _pad_markers.has(b.pad_id):
		(_pad_markers[b.pad_id] as Node3D).visible = false


func _enhance_glb_materials(root: Node, level: int = 1, low_power: bool = false, damaged: bool = false) -> void:
	var energy_mult: float = 0.40 if low_power else (1.0 + float(level - 1) * 0.22)
	for child in root.get_children():
		if child is MeshInstance3D:
			var mi := child as MeshInstance3D
			var mesh := mi.mesh
			if mesh != null:
				for surf_i in range(mesh.get_surface_count()):
					var src_mat := mesh.surface_get_material(surf_i)
					if src_mat == null:
						continue
					var mname := src_mat.resource_name.to_lower()
					var mat := StandardMaterial3D.new()
					if src_mat is StandardMaterial3D:
						var s := src_mat as StandardMaterial3D
						mat.albedo_color = s.albedo_color
						mat.metallic = s.metallic
						mat.roughness = s.roughness
						mat.emission_enabled = s.emission_enabled
						mat.emission = s.emission

					if "windows" in mname:
						mat.albedo_color = Color.WHITE
						mat.albedo_texture = _tex_win_alb
						mat.normal_enabled = true
						mat.normal_texture = _tex_win_nrm
						mat.emission_enabled = true
						mat.emission = Color.WHITE
						mat.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
						mat.emission_texture = _tex_win_emi
						mat.emission_energy_multiplier = 2.35 * energy_mult
						mat.metallic = 0.25
						mat.roughness = 0.22
						mat.uv1_scale = Vector3(0.65, 0.65, 0.65)
						mat.uv1_triplanar = true
					elif "obsidian" in mname:
						mat.albedo_color = mat.albedo_color.lightened(0.38)
						mat.albedo_texture = _tex_obs_alb
						mat.normal_enabled = true
						mat.normal_texture = _tex_obs_nrm
						mat.roughness_texture = _tex_obs_rgh
						mat.metallic = 0.62
						mat.roughness = 0.36
						mat.uv1_scale = Vector3(0.45, 0.45, 0.45)
						mat.uv1_triplanar = true
					elif "glass" in mname:
						mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
						mat.albedo_color = Color(0.16, 0.62, 0.46, 0.62)
						mat.emission_enabled = true
						mat.emission = Color(0.10, 0.85, 0.48)
						mat.emission_energy_multiplier = 0.85 * energy_mult
					elif "emissive" in mname:
						mat.emission_enabled = true
						mat.emission_energy_multiplier = 1.55 * energy_mult

					if damaged:
						mat.albedo_color = mat.albedo_color.lerp(Color(0.85, 0.15, 0.12), 0.25)

					mi.set_surface_override_material(surf_i, mat)
		_enhance_glb_materials(child, level, low_power, damaged)


# =============================================================================
# LIVE 3D RAID COMBAT (HOSTILE DRONES + TURRET PLASMA BEAMS)
# =============================================================================
func _on_raid_started(_info: Dictionary) -> void:
	_clear_raid_visuals()
	var drone_scene := load("res://assets/models/raider_drone.glb") as PackedScene
	if drone_scene == null:
		return
	for i in range(6):
		var d := drone_scene.instantiate() as Node3D
		d.scale = Vector3.ONE * 1.15
		_enhance_glb_materials(d)
		_raid_root.add_child(d)
		_raider_drones.append({
			"node": d,
			"angle": float(i) * TAU / 6.0,
			"radius": 13.0 + float(i % 2) * 5.0,
			"y": 7.5 + float(i % 3) * 1.8,
			"speed": 0.95 + float(i % 2) * 0.35,
		})


func _on_raid_resolved(_result: Dictionary) -> void:
	_clear_raid_visuals()


func _clear_raid_visuals() -> void:
	for d in _raider_drones:
		if is_instance_valid(d["node"]):
			(d["node"] as Node3D).queue_free()
	_raider_drones.clear()
	for l in _laser_beams:
		if is_instance_valid(l["node"]):
			(l["node"] as Node3D).queue_free()
	_laser_beams.clear()


func _update_raid_combat(delta: float) -> void:
	for d in _raider_drones:
		d["angle"] = float(d["angle"]) + float(d["speed"]) * delta
		var a: float = d["angle"]
		var r: float = d["radius"]
		var pos := Vector3(cos(a) * r, float(d["y"]) + sin(a * 3.0) * 0.8, sin(a) * r)
		var next := Vector3(cos(a + 0.1) * r, float(d["y"]), sin(a + 0.1) * r)
		var n: Node3D = d["node"]
		n.position = pos
		n.look_at(next, Vector3.UP)

	# Fade active laser beams
	for i in range(_laser_beams.size() - 1, -1, -1):
		_laser_beams[i]["ttl"] = float(_laser_beams[i]["ttl"]) - delta
		if float(_laser_beams[i]["ttl"]) <= 0.0:
			if is_instance_valid(_laser_beams[i]["node"]):
				(_laser_beams[i]["node"] as Node3D).queue_free()
			_laser_beams.remove_at(i)

	# Fire plasma beams from Aegis Turrets & Citadel at Raider Drones
	_laser_cooldown -= delta
	if _laser_cooldown <= 0.0 and not _raider_drones.is_empty():
		_laser_cooldown = 0.32
		var bmap := GameState.sim.get_active_buildings()
		var shooters: Array[Vector3] = []
		for pid in bmap:
			var b: BuildingInstance = bmap[pid]
			if b.type_id in ["aegis_turret", "citadel_core", "shield_spire"] and b.is_active():
				var pad := SectorData.get_pad(pid)
				if not pad.is_empty():
					shooters.append((pad["pos"] as Vector3) + Vector3(0.0, 2.8, 0.0))
		for origin in shooters:
			var target_d: Dictionary = _raider_drones[randi() % _raider_drones.size()]
			var target_pos: Vector3 = (target_d["node"] as Node3D).position
			_spawn_laser_beam(origin, target_pos)


func _spawn_laser_beam(from_pos: Vector3, to_pos: Vector3) -> void:
	var diff := to_pos - from_pos
	var dist := diff.length()
	if dist < 0.2:
		return
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(0.14, 0.14, dist)
	mi.mesh = bm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(1.0, 0.22, 0.18)
	mat.emission_enabled = true
	mat.emission = Color(1.0, 0.35, 0.16)
	mat.emission_energy_multiplier = 5.0
	mi.material_override = mat
	_raid_root.add_child(mi)
	mi.look_at_from_position((from_pos + to_pos) * 0.5, to_pos, Vector3.UP)
	_laser_beams.append({"node": mi, "ttl": 0.18})


# =============================================================================
# SELECTION & HOLOGRAPHIC PLACEMENT GHOST
# =============================================================================
func _on_selection_changed(pad_id: String) -> void:
	if pad_id.is_empty():
		_selection_ring.visible = false
		return
	var pad := SectorData.get_pad(pad_id)
	if pad.is_empty():
		_selection_ring.visible = false
		return
	_selection_ring.position = pad["pos"] + Vector3(0.0, 0.15, 0.0)
	var torus := _selection_ring.mesh as TorusMesh
	torus.inner_radius = 4.0 if pad_id == "pad_core" else 2.65
	torus.outer_radius = torus.inner_radius + 0.24
	_selection_ring.visible = true


func _on_build_mode_changed(active: bool, type_id: String, target_pad_id: String) -> void:
	for c in _ghost_root.get_children():
		c.queue_free()
	if not active or type_id.is_empty() or target_pad_id.is_empty():
		_ghost_root.visible = false
		return
	var pad := SectorData.get_pad(target_pad_id)
	var def := BuildingCatalog.get_def(type_id)
	if pad.is_empty() or def.is_empty():
		_ghost_root.visible = false
		return

	var path: String = str(def["model_path"])
	if not _model_cache.has(path):
		_model_cache[path] = load(path)
	var scene: PackedScene = _model_cache[path]
	if scene == null:
		return

	var ghost := scene.instantiate() as Node3D
	var check := GameState.sim.can_place_building(target_pad_id, type_id)
	var gmat := ShaderMaterial.new()
	gmat.shader = _sh_ghost
	gmat.set_shader_parameter(
		"hologram_color",
		Color(0.14, 0.95, 0.52) if bool(check["ok"]) else Color(1.0, 0.18, 0.22)
	)
	_apply_override_recursive(ghost, gmat)
	_ghost_root.position = pad["pos"] + Vector3(0.0, 0.08, 0.0)
	_ghost_root.rotation_degrees.y = float(pad["rot_y"])
	_ghost_root.add_child(ghost)
	_ghost_root.visible = true


func _apply_override_recursive(node: Node, mat: Material) -> void:
	if node is MeshInstance3D:
		(node as MeshInstance3D).material_override = mat
	for c in node.get_children():
		_apply_override_recursive(c, mat)


func _apply_quality_profile(profile: String) -> void:
	if world_env == null or key_light == null:
		return
	var env := world_env.environment
	match profile:
		GameState.QUALITY_LOW:
			key_light.shadow_enabled = false
			env.glow_enabled = false
			if _dust_particles != null:
				_dust_particles.emitting = false
		GameState.QUALITY_MEDIUM:
			key_light.shadow_enabled = true
			env.glow_enabled = true
			env.glow_intensity = 0.65
			if _dust_particles != null:
				_dust_particles.emitting = true
		_:
			key_light.shadow_enabled = true
			env.glow_enabled = true
			env.glow_intensity = 0.85
			if _dust_particles != null:
				_dust_particles.emitting = true


func _create_cylinder(top_r: float, bot_r: float, h: float, segs: int, mat: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = top_r
	cm.bottom_radius = bot_r
	cm.height = h
	cm.radial_segments = segs
	mi.mesh = cm
	mi.material_override = mat
	return mi
