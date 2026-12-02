class_name SectorRenderer
extends Node3D

## Builds and manages the 3D subterranean cavern, stepped industrial decks,
## PBR-enhanced .glb buildings, shaders, lighting, particles, and placement ghosts
## for Sector 01 — The Foundry.

var world_env: WorldEnvironment
var key_light: DirectionalLight3D
var _dust_particles: GPUParticles3D
var _command_halo: MeshInstance3D
var _selection_ring: MeshInstance3D
var _ghost_root: Node3D

var _pad_markers: Dictionary = {}       # pad_id -> Node3D
var _building_nodes: Dictionary = {}    # pad_id -> Node3D
var _model_cache: Dictionary = {}       # model_path -> PackedScene

# Shared PBR textures & shaders
var _tex_steel_alb: Texture2D
var _tex_steel_nrm: Texture2D
var _tex_steel_rgh: Texture2D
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


func _ready() -> void:
	_load_shared_resources()
	_build_environment_and_lights()
	_build_cavern_architecture()
	_build_pads_and_conduits()
	_build_ambient_particles()
	_build_selection_and_ghost_nodes()

	# Ambient transport pods
	var traffic := AmbientTraffic.new()
	traffic.name = "AmbientTraffic"
	add_child(traffic)

	# Connect to simulation & state
	GameState.sim.building_placed.connect(_on_building_placed)
	GameState.sim.building_updated.connect(_on_building_updated)
	GameState.sim.building_removed.connect(_on_building_removed)
	GameState.selection_changed.connect(_on_selection_changed)
	GameState.build_mode_changed.connect(_on_build_mode_changed)
	GameState.quality_changed.connect(_apply_quality_profile)
	GameState.world_reloaded.connect(rebuild_all_buildings)

	rebuild_all_buildings()
	_apply_quality_profile(GameState.quality_profile)


func _process(delta: float) -> void:
	if _command_halo != null:
		_command_halo.rotate_y(delta * 0.55)
	if _selection_ring != null and _selection_ring.visible:
		_selection_ring.rotate_y(delta * 0.9)
		var pulse := 1.0 + 0.045 * sin(Time.get_ticks_msec() * 0.005)
		_selection_ring.scale = Vector3(pulse, 1.0, pulse)

	# Smooth construction rise animation
	for pad_id in _building_nodes:
		if not GameState.sim.buildings.has(pad_id):
			continue
		var b: BuildingInstance = GameState.sim.buildings[pad_id]
		var node: Node3D = _building_nodes[pad_id]
		if b.state == BuildingInstance.State.UNDER_CONSTRUCTION:
			var prog := clampf(b.construction_progress, 0.08, 1.0)
			node.scale = Vector3(1.0, prog, 1.0)


func _load_shared_resources() -> void:
	_tex_steel_alb = load("res://assets/textures/steel_albedo.png")
	_tex_steel_nrm = load("res://assets/textures/steel_normal.png")
	_tex_steel_rgh = load("res://assets/textures/steel_roughness.png")
	_tex_win_alb = load("res://assets/textures/windows_albedo.png")
	_tex_win_emi = load("res://assets/textures/windows_emissive.png")
	_tex_win_nrm = load("res://assets/textures/windows_normal.png")
	_tex_deck_alb = load("res://assets/textures/deck_albedo.png")
	_tex_deck_nrm = load("res://assets/textures/deck_normal.png")
	_tex_deck_emi = load("res://assets/textures/deck_emissive.png")
	_tex_rock_alb = load("res://assets/textures/rock_albedo.png")
	_tex_rock_nrm = load("res://assets/textures/rock_normal.png")

	_sh_conduit = load("res://assets/shaders/power_conduit.gdshader")
	_sh_beam = load("res://assets/shaders/energy_beam.gdshader")
	_sh_shaft = load("res://assets/shaders/cavern_light_shaft.gdshader")
	_sh_ghost = load("res://assets/shaders/placement_ghost.gdshader")


func _build_environment_and_lights() -> void:
	var env := Environment.new()
	# Dark subterranean cavern sky for rich metallic PBR reflections (cool zenith + warm foundry nadir)
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.08, 0.16, 0.28)
	sky_mat.sky_horizon_color = Color(0.11, 0.18, 0.28)
	sky_mat.ground_horizon_color = Color(0.14, 0.11, 0.09)
	sky_mat.ground_bottom_color = Color(0.08, 0.05, 0.04)
	sky_mat.sky_energy_multiplier = 1.15
	sky.sky_material = sky_mat

	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.025, 0.038, 0.068)
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 0.85
	env.ambient_light_color = Color(0.18, 0.28, 0.42)
	env.ambient_light_energy = 0.88
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY

	# ACES Filmic tonemapping + restrained HDR multi-level bloom (preserves saturated cyan & amber)
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.08
	env.tonemap_white = 8.0

	env.glow_enabled = true
	env.glow_intensity = 0.65
	env.glow_strength = 0.92
	env.glow_bloom = 0.26
	env.glow_hdr_threshold = 1.05
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	env.set_glow_level(1, 0.5)
	env.set_glow_level(2, 0.9)
	env.set_glow_level(3, 0.65)
	env.set_glow_level(4, 0.35)

	# Subterranean depth & abyssal height fog
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_light_color = Color(0.065, 0.115, 0.205)
	env.fog_light_energy = 1.05
	env.fog_density = 0.0105
	env.fog_height = -6.0
	env.fog_height_density = 0.24

	world_env = WorldEnvironment.new()
	world_env.name = "WorldEnvironment"
	world_env.environment = env
	add_child(world_env)

	# Primary Key Light (cool surface-aperture blue-white light)
	key_light = DirectionalLight3D.new()
	key_light.name = "CavernKeyLight"
	key_light.light_color = Color(0.72, 0.86, 1.0)
	key_light.light_energy = 1.65
	key_light.shadow_enabled = true
	key_light.shadow_bias = 0.04
	key_light.directional_shadow_max_distance = 75.0
	key_light.rotation_degrees = Vector3(-48.0, 32.0, 0.0)
	add_child(key_light)

	# Secondary Warm Foundry Rim Bounce Light (illuminates steel edges & turbine details)
	var rim_light := DirectionalLight3D.new()
	rim_light.name = "FoundryWarmBounce"
	rim_light.light_color = Color(1.0, 0.66, 0.30)
	rim_light.light_energy = 0.68
	rim_light.shadow_enabled = false
	rim_light.rotation_degrees = Vector3(-24.0, -145.0, 0.0)
	add_child(rim_light)

	# Localized accent omni lights
	_add_accent_light("CoreCyanLight", Vector3(0.0, 6.8, 0.0), Color(0.0, 0.84, 1.0), 2.4, 22.0)
	_add_accent_light("FoundryAmberLight", Vector3(8.5, 3.8, 4.5), Color(1.0, 0.62, 0.18), 2.0, 18.0)
	_add_accent_light("AquiferBlueLight", Vector3(-9.0, 3.8, -2.5), Color(0.18, 0.58, 1.0), 1.8, 16.0)
	_add_accent_light("AbyssFurnaceGlow", Vector3(0.0, -7.5, 0.0), Color(0.95, 0.44, 0.12), 2.6, 28.0)


func _add_accent_light(lname: String, pos: Vector3, col: Color, energy: float, rng: float) -> void:
	var l := OmniLight3D.new()
	l.name = lname
	l.position = pos
	l.light_color = col
	l.light_energy = energy
	l.omni_range = rng
	l.omni_attenuation = 1.45
	l.shadow_enabled = false
	add_child(l)


func _make_deck_material(uv_scale: Vector3) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = _tex_deck_alb
	m.normal_enabled = true
	m.normal_texture = _tex_deck_nrm
	m.normal_scale = 1.2
	m.emission_enabled = true
	m.emission = Color.WHITE
	m.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	m.emission_texture = _tex_deck_emi
	m.emission_energy_multiplier = 2.0
	m.metallic = 0.56
	m.roughness = 0.44
	m.uv1_scale = uv_scale
	m.uv1_triplanar = true
	return m


func _make_rock_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = _tex_rock_alb
	m.normal_enabled = true
	m.normal_texture = _tex_rock_nrm
	m.normal_scale = 1.8
	m.metallic = 0.08
	m.roughness = 0.90
	m.uv1_scale = Vector3(0.18, 0.18, 0.18)
	m.uv1_triplanar = true
	return m


func _build_cavern_architecture() -> void:
	var env_root := Node3D.new()
	env_root.name = "CavernArchitecture"
	add_child(env_root)

	var deck_mat := _make_deck_material(Vector3(0.28, 0.28, 0.28))
	var steel_mat := StandardMaterial3D.new()
	steel_mat.albedo_texture = _tex_steel_alb
	steel_mat.normal_enabled = true
	steel_mat.normal_texture = _tex_steel_nrm
	steel_mat.roughness_texture = _tex_steel_rgh
	steel_mat.metallic = 0.80
	steel_mat.roughness = 0.38
	steel_mat.uv1_scale = Vector3(0.4, 0.4, 0.4)
	steel_mat.uv1_triplanar = true

	var rock_mat := _make_rock_material()

	# 1. Central Raised Citadel Octagonal Plinth (y = 0.85)
	var core_plinth := _create_cylinder(5.2, 5.8, 1.3, 8, deck_mat)
	core_plinth.position = Vector3(0.0, 0.20, 0.0)
	core_plinth.rotation_degrees.y = 22.5
	env_root.add_child(core_plinth)

	# Glowing cyan rim ring framing the bevel edge (sits below top deck so deck texture stays visible!)
	var core_rim_mat := StandardMaterial3D.new()
	core_rim_mat.albedo_color = Color(0.0, 0.78, 0.96)
	core_rim_mat.emission_enabled = true
	core_rim_mat.emission = Color(0.0, 0.82, 1.0)
	core_rim_mat.emission_energy_multiplier = 1.9
	var core_rim := _create_cylinder(5.34, 5.44, 0.14, 8, core_rim_mat)
	core_rim.position = Vector3(0.0, 0.72, 0.0)
	core_rim.rotation_degrees.y = 22.5
	env_root.add_child(core_rim)

	# 2. Main Inner Foundry Octagonal Deck (y = 0.25, radius ~13.8)
	var main_deck := _create_cylinder(13.8, 12.6, 1.8, 8, deck_mat)
	main_deck.position = Vector3(0.0, -0.65, 0.0)
	main_deck.rotation_degrees.y = 22.5
	env_root.add_child(main_deck)

	# Structural underside steel collar descending into the chasm
	var under_collar := _create_cylinder(11.6, 8.2, 6.5, 8, steel_mat)
	under_collar.position = Vector3(0.0, -4.8, 0.0)
	under_collar.rotation_degrees.y = 22.5
	env_root.add_child(under_collar)

	# 3. Four Radial Transit Bridges + Outer Abyss Piers (N, E, S, W)
	var cardinals := [
		Vector3(0.0, 0.0, -1.0),
		Vector3(1.0, 0.0, 0.0),
		Vector3(0.0, 0.0, 1.0),
		Vector3(-1.0, 0.0, 0.0),
	]
	for dir_v in cardinals:
		var bridge := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(3.6, 0.65, 9.5) if abs(dir_v.z) > 0.5 else Vector3(9.5, 0.65, 3.6)
		bridge.mesh = bm
		bridge.material_override = steel_mat
		bridge.position = dir_v * 14.5 + Vector3(0.0, -0.45, 0.0)
		env_root.add_child(bridge)

		# Outer pier platform
		var pier := _create_cylinder(3.4, 2.8, 1.5, 8, deck_mat)
		pier.position = dir_v * 16.5 + Vector3(0.0, -1.10, 0.0)
		pier.rotation_degrees.y = 22.5
		env_root.add_child(pier)

		# Support column under each outer pier plunging into the abyss
		var leg := _create_cylinder(1.5, 1.9, 11.0, 6, steel_mat)
		leg.position = dir_v * 16.5 + Vector3(0.0, -7.2, 0.0)
		env_root.add_child(leg)

	# 4. Deep Subterranean Abyss Floor with distant warm furnace strips
	var abyss := MeshInstance3D.new()
	var ab_mesh := PlaneMesh.new()
	ab_mesh.size = Vector2(140.0, 140.0)
	abyss.mesh = ab_mesh
	abyss.material_override = rock_mat
	abyss.position = Vector3(0.0, -11.5, 0.0)
	env_root.add_child(abyss)

	# Distant lower-city glow strips in the abyss for immense vertical depth
	var abyss_amber := StandardMaterial3D.new()
	abyss_amber.albedo_color = Color(1.0, 0.55, 0.14)
	abyss_amber.emission_enabled = true
	abyss_amber.emission = Color(1.0, 0.52, 0.10)
	abyss_amber.emission_energy_multiplier = 2.6
	for i in range(10):
		var a := float(i) * TAU / 10.0 + 0.3
		var strip := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(5.5, 0.25, 0.8)
		strip.mesh = sm
		strip.material_override = abyss_amber
		strip.position = Vector3(cos(a) * 19.5, -10.8, sin(a) * 19.5)
		strip.rotation.y = -a
		env_root.add_child(strip)

	# 5. Towering Cavern Basalt Rock Ring & Massive Support Pillars
	var rng := RandomNumberGenerator.new()
	rng.seed = 4201
	for i in range(18):
		var ang := float(i) * TAU / 18.0
		var dist := rng.randf_range(31.0, 39.0)
		var height := rng.randf_range(26.0, 44.0)
		var rad := rng.randf_range(6.5, 10.5)
		var cliff := _create_cylinder(rad * 0.72, rad * 1.15, height, 6, rock_mat)
		cliff.position = Vector3(cos(ang) * dist, height * 0.35 - 12.0, sin(ang) * dist)
		cliff.rotation.y = rng.randf_range(0.0, TAU)
		env_root.add_child(cliff)

	var pillar_scene := load("res://assets/models/cavern_pillar.glb") as PackedScene
	if pillar_scene != null:
		for i in range(6):
			var ang := float(i) * TAU / 6.0 + 0.52
			var p := pillar_scene.instantiate() as Node3D
			p.position = Vector3(cos(ang) * 26.5, -11.5, sin(ang) * 26.5)
			p.rotation.y = ang
			_enhance_glb_materials(p)
			env_root.add_child(p)

	# 6. Central Volumetric Cyan Energy Beam & Rotating Halo Ring
	var beam := MeshInstance3D.new()
	var bm_cyl := CylinderMesh.new()
	bm_cyl.top_radius = 1.15
	bm_cyl.bottom_radius = 0.72
	bm_cyl.height = 24.0
	bm_cyl.radial_segments = 16
	beam.mesh = bm_cyl
	var beam_mat := ShaderMaterial.new()
	beam_mat.shader = _sh_beam
	beam.material_override = beam_mat
	beam.position = Vector3(0.0, 15.8, 0.0)
	env_root.add_child(beam)

	_command_halo = MeshInstance3D.new()
	var halo_mesh := TorusMesh.new()
	halo_mesh.inner_radius = 1.85
	halo_mesh.outer_radius = 2.08
	halo_mesh.rings = 24
	halo_mesh.ring_segments = 8
	_command_halo.mesh = halo_mesh
	_command_halo.material_override = core_rim_mat
	_command_halo.position = Vector3(0.0, 9.2, 0.0)
	env_root.add_child(_command_halo)

	# 7. Descending Volumetric-Style Cavern Light Shafts
	var shaft_positions := [
		Vector3(-6.0, 13.0, -8.0),
		Vector3(9.0, 14.0, -5.0),
		Vector3(0.0, 15.0, 4.0),
	]
	for sp in shaft_positions:
		var shaft := MeshInstance3D.new()
		var sc := CylinderMesh.new()
		sc.top_radius = 2.4
		sc.bottom_radius = 6.2
		sc.height = 30.0
		sc.radial_segments = 14
		shaft.mesh = sc
		var smat := ShaderMaterial.new()
		smat.shader = _sh_shaft
		shaft.material_override = smat
		shaft.position = sp
		shaft.rotation_degrees = Vector3(14.0, 0.0, -10.0)
		env_root.add_child(shaft)


func _build_pads_and_conduits() -> void:
	var pads_root := Node3D.new()
	pads_root.name = "BuildPads"
	add_child(pads_root)

	var conduit_mat := ShaderMaterial.new()
	conduit_mat.shader = _sh_conduit

	var pad_idle_mat := StandardMaterial3D.new()
	pad_idle_mat.albedo_color = Color(0.08, 0.28, 0.38)
	pad_idle_mat.emission_enabled = true
	pad_idle_mat.emission = Color(0.0, 0.78, 0.96)
	pad_idle_mat.emission_energy_multiplier = 1.65

	for p in SectorData.PADS:
		var pad_id: String = p["id"]
		var pos: Vector3 = p["pos"]

		# Glowing animated power conduit linking every pad back to Central Command
		if pad_id != "pad_core":
			var start_v := Vector3(0.0, 0.30, 0.0)
			var end_v := Vector3(pos.x, maxf(pos.y, 0.26) + 0.02, pos.z)
			var diff := end_v - start_v
			var length := diff.length()
			var conduit := MeshInstance3D.new()
			var cm := BoxMesh.new()
			cm.size = Vector3(0.30, 0.06, length)
			conduit.mesh = cm
			conduit.material_override = conduit_mat
			conduit.look_at_from_position((start_v + end_v) * 0.5, end_v, Vector3.UP)
			pads_root.add_child(conduit)

		# Clickable collision body for tap picking
		var body := StaticBody3D.new()
		body.name = "PadCollider_%s" % pad_id
		body.position = pos
		body.set_meta("pad_id", pad_id)
		var col := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(5.6, 5.2, 5.6) if pad_id == "pad_core" else Vector3(4.8, 3.6, 4.8)
		col.shape = box
		col.position = Vector3(0.0, 1.5, 0.0)
		body.add_child(col)
		pads_root.add_child(body)

		# Empty-pad illuminated corner frame (hidden once a building occupies the pad)
		if pad_id != "pad_core":
			var marker := Node3D.new()
			marker.name = "PadMarker_%s" % pad_id
			marker.position = pos + Vector3(0.0, 0.05, 0.0)
			marker.rotation_degrees.y = float(p["rot_y"])
			for cx in [-1.95, 1.95]:
				for cz in [-1.95, 1.95]:
					var post := MeshInstance3D.new()
					var pm := BoxMesh.new()
					pm.size = Vector3(0.55, 0.09, 0.14)
					post.mesh = pm
					post.material_override = pad_idle_mat
					post.position = Vector3(cx * 0.86, 0.0, cz)
					marker.add_child(post)

					var post2 := MeshInstance3D.new()
					var pm2 := BoxMesh.new()
					pm2.size = Vector3(0.14, 0.09, 0.55)
					post2.mesh = pm2
					post2.material_override = pad_idle_mat
					post2.position = Vector3(cx, 0.0, cz * 0.86)
					marker.add_child(post2)
			pads_root.add_child(marker)
			_pad_markers[pad_id] = marker


func _build_ambient_particles() -> void:
	_dust_particles = GPUParticles3D.new()
	_dust_particles.name = "CavernDustParticles"
	_dust_particles.amount = 110
	_dust_particles.lifetime = 8.0
	_dust_particles.position = Vector3(0.0, 2.0, 0.0)

	var proc := ParticleProcessMaterial.new()
	proc.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	proc.emission_box_extents = Vector3(22.0, 8.0, 22.0)
	proc.direction = Vector3(0.1, 1.0, 0.0)
	proc.spread = 28.0
	proc.initial_velocity_min = 0.35
	proc.initial_velocity_max = 0.85
	proc.gravity = Vector3(0.0, 0.06, 0.0)
	proc.scale_min = 0.06
	proc.scale_max = 0.14
	proc.color = Color(0.55, 0.82, 1.0, 0.55)
	_dust_particles.process_material = proc

	var quad := QuadMesh.new()
	quad.size = Vector2(0.08, 0.08)
	var pmat := StandardMaterial3D.new()
	pmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	pmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	pmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	pmat.albedo_color = Color(0.55, 0.85, 1.0, 0.35)
	pmat.emission_enabled = true
	pmat.emission = Color(0.35, 0.72, 1.0)
	pmat.emission_energy_multiplier = 1.15
	quad.material = pmat
	_dust_particles.draw_pass_1 = quad
	add_child(_dust_particles)


func _build_selection_and_ghost_nodes() -> void:
	_selection_ring = MeshInstance3D.new()
	_selection_ring.name = "SelectionRing"
	var torus := TorusMesh.new()
	torus.inner_radius = 2.65
	torus.outer_radius = 2.88
	torus.rings = 32
	torus.ring_segments = 8
	_selection_ring.mesh = torus
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.0, 0.90, 1.0)
	smat.emission_enabled = true
	smat.emission = Color(0.0, 0.92, 1.0)
	smat.emission_energy_multiplier = 3.2
	_selection_ring.material_override = smat
	_selection_ring.visible = false
	add_child(_selection_ring)

	_ghost_root = Node3D.new()
	_ghost_root.name = "PlacementGhostRoot"
	_ghost_root.visible = false
	add_child(_ghost_root)


func rebuild_all_buildings() -> void:
	for pid in _building_nodes:
		var n: Node3D = _building_nodes[pid]
		if is_instance_valid(n):
			n.queue_free()
	_building_nodes.clear()

	for pid in _pad_markers:
		(_pad_markers[pid] as Node3D).visible = true

	for pid in GameState.sim.buildings:
		var b: BuildingInstance = GameState.sim.buildings[pid]
		_spawn_building_visual(b)


func _on_building_placed(b: BuildingInstance) -> void:
	_spawn_building_visual(b)


func _on_building_updated(b: BuildingInstance) -> void:
	_spawn_building_visual(b)


func _on_building_removed(pad_id: String) -> void:
	if _building_nodes.has(pad_id):
		var n: Node3D = _building_nodes[pad_id]
		if is_instance_valid(n):
			n.queue_free()
		_building_nodes.erase(pad_id)
	if _pad_markers.has(pad_id):
		(_pad_markers[pad_id] as Node3D).visible = true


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

	# Visible architectural scale & radiance upgrade across Levels 1–3
	var lvl_boost := 1.0 + float(b.level - 1) * 0.12
	inst.scale = Vector3(1.0 + float(b.level - 1) * 0.04, lvl_boost, 1.0 + float(b.level - 1) * 0.04)

	_enhance_glb_materials(inst, b.level, b.state == BuildingInstance.State.LOW_POWER)

	# Level 2+ adds an elevated illuminated upgrade collar/halo around the facility
	if b.level >= 2:
		var badge := MeshInstance3D.new()
		var tm := TorusMesh.new()
		tm.inner_radius = 2.15 if b.type_id != "central_command" else 3.25
		tm.outer_radius = tm.inner_radius + 0.12
		tm.rings = 24
		badge.mesh = tm
		var bmat := StandardMaterial3D.new()
		var acc: Color = def.get("accent_color", Color(0.0, 0.85, 1.0))
		bmat.albedo_color = acc
		bmat.emission_enabled = true
		bmat.emission = acc
		bmat.emission_energy_multiplier = 2.4 + float(b.level) * 0.7
		badge.material_override = bmat
		badge.position = Vector3(0.0, 0.35, 0.0)
		inst.add_child(badge)

	add_child(inst)
	_building_nodes[b.pad_id] = inst

	if _pad_markers.has(b.pad_id):
		(_pad_markers[b.pad_id] as Node3D).visible = false


func _enhance_glb_materials(root: Node, level: int = 1, low_power: bool = false) -> void:
	var energy_mult: float = 0.45 if low_power else 1.0 + float(level - 1) * 0.28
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
						mat.emission_energy_multiplier = 2.2 * energy_mult
						mat.metallic = 0.28
						mat.roughness = 0.22
						mat.uv1_scale = Vector3(0.65, 0.65, 0.65)
						mat.uv1_triplanar = true
					elif "steel" in mname:
						mat.albedo_color = mat.albedo_color.lightened(0.28)
						mat.albedo_texture = _tex_steel_alb
						mat.normal_enabled = true
						mat.normal_texture = _tex_steel_nrm
						mat.roughness_texture = _tex_steel_rgh
						mat.metallic = 0.58
						mat.roughness = 0.42
						mat.uv1_scale = Vector3(0.45, 0.45, 0.45)
						mat.uv1_triplanar = true
					elif "rock" in mname:
						mat.albedo_texture = _tex_rock_alb
						mat.normal_enabled = true
						mat.normal_texture = _tex_rock_nrm
						mat.uv1_scale = Vector3(0.22, 0.22, 0.22)
						mat.uv1_triplanar = true
					elif "emissive" in mname:
						mat.emission_enabled = true
						mat.emission_energy_multiplier = 1.95 * energy_mult

					mi.set_surface_override_material(surf_i, mat)
		_enhance_glb_materials(child, level, low_power)


func _on_selection_changed(pad_id: String) -> void:
	if pad_id.is_empty():
		_selection_ring.visible = false
		return
	var pad := SectorData.get_pad(pad_id)
	if pad.is_empty():
		_selection_ring.visible = false
		return
	_selection_ring.position = pad["pos"] + Vector3(0.0, 0.14, 0.0)
	var is_core := (pad_id == "pad_core")
	var torus := _selection_ring.mesh as TorusMesh
	torus.inner_radius = 3.85 if is_core else 2.55
	torus.outer_radius = torus.inner_radius + 0.22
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
		Color(0.08, 0.95, 0.56) if bool(check["ok"]) else Color(1.0, 0.20, 0.22)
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
			env.fog_enabled = true
			if _dust_particles != null:
				_dust_particles.emitting = false
		GameState.QUALITY_MEDIUM:
			key_light.shadow_enabled = true
			env.glow_enabled = true
			env.glow_intensity = 0.65
			env.fog_enabled = true
			if _dust_particles != null:
				_dust_particles.emitting = true
		_:
			# HIGH
			key_light.shadow_enabled = true
			env.glow_enabled = true
			env.glow_intensity = 0.85
			env.fog_enabled = true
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
