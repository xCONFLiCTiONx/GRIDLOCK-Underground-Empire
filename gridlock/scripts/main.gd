extends Node3D

## Root bootstrap controller for GRIDLOCK — Underground Empire.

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
	get_viewport().get_texture().get_image().save_png(out_dir.path_join("01_foundry_overview.png"))

	# Capture 2: Select Central Command to show selection ring & inspector
	GameState.select_pad("pad_core")
	await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join("02_building_inspector.png"))

	# Capture 3: Enter build mode on an empty pad to show holographic ghost & build bar
	GameState.enter_build_mode("filtration_plant", "pad_n1")
	await get_tree().create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out_dir.path_join("03_build_placement.png"))

	get_tree().quit()


func _on_pad_tapped(pad_id: String) -> void:
	if pad_id.is_empty():
		GameState.select_pad("")
		GameState.cancel_build_mode()
		return
	if GameState.build_mode_active and not GameState.sim.buildings.has(pad_id):
		GameState.set_build_preview_pad(pad_id)
	else:
		GameState.select_pad(pad_id)
