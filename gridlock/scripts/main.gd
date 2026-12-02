extends Node3D

## Root bootstrap controller for GRIDLOCK 2.0 — Underground Empire.

@onready var sector_renderer: SectorRenderer = $SectorRenderer
@onready var camera_rig: CameraRig = $CameraRig
@onready var hud: HudController = $HudController


func _ready() -> void:
	camera_rig.pad_tapped.connect(_on_pad_tapped)
	hud.recenter_requested.connect(func(): camera_rig.recenter(false))

	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--capture="):
			var out_dir := arg.trim_prefix("--capture=")
			_run_visual_capture(out_dir)


func _run_visual_capture(out_dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(out_dir)
	await get_tree().create_timer(1.2).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join("01_obsidian_foundry.png"))

	# Capture 2: Build Mode holographic placement
	GameState.enter_build_mode("research_nexus", "pad_se1")
	await get_tree().create_timer(0.45).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join("02_build_mode.png"))
	GameState.cancel_build_mode()

	# Capture 3: Research Tree Modal
	hud.open_research_modal()
	await get_tree().create_timer(0.35).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join("03_research_tree.png"))

	# Capture 4: Operations Modal (with custom ops_banner artwork)
	hud.open_ops_modal()
	await get_tree().create_timer(0.35).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join("04_operations.png"))

	# Capture 5: Sector Map Modal
	hud.open_sectors_modal()
	await get_tree().create_timer(0.35).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join("05_sector_map.png"))

	get_tree().quit()


func _on_pad_tapped(pad_id: String) -> void:
	if pad_id.is_empty():
		GameState.select_pad("")
		GameState.cancel_build_mode()
		return
	var bmap := GameState.sim.get_active_buildings()
	if GameState.build_mode_active and not bmap.has(pad_id):
		GameState.set_build_preview_pad(pad_id)
	else:
		GameState.select_pad(pad_id)
