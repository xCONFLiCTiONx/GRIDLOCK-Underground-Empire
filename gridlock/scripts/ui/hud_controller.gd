class_name HudController
extends CanvasLayer

## GRIDLOCK 2.0 — Complete Obsidian/Crimson/Orange Tactical Command HUD.
## Features:
## - Single-row Empire Telemetry Bar (Credits, Power, Water, Food, Minerals, Research, Pop/Cap, Def/Threat)
## - Left Tactical Dock: BUILD, RESEARCH, OPS, SECTORS, EMPIRE, SYSTEM
## - Top-Right 10-Stage Campaign Milestone Card with live progress & CLAIM REWARD
## - Live Raid Alert Tactical Banner with Emergency Overcharge button
## - Dynamic Choice Event Modal
## - Contextual Right Building Inspector (Upgrade Lv 1-5, Overclock, Repair, Decommission)
## - Contextual Bottom Build Catalog with 10 facilities + instant validation

signal recenter_requested()

var _res_labels: Dictionary = {}
var _rate_labels: Dictionary = {}
var _sector_btn: Button
var _clock_label: Label
var _speed_buttons: Array[Button] = []

var _nav_build_btn: Button
var _nav_tech_btn: Button
var _nav_ops_btn: Button
var _nav_sector_btn: Button

# Mission & Raid cards
var _mission_panel: PanelContainer
var _mission_stage_lbl: Label
var _mission_goal_lbl: Label
var _mission_prog_bar: ProgressBar
var _mission_prog_lbl: Label
var _mission_claim_btn: Button

var _raid_banner: PanelContainer
var _raid_lbl: Label

# Inspector
var _inspector_panel: PanelContainer
var _insp_title: Label
var _insp_sub: Label
var _insp_status: Label
var _insp_desc: Label
var _insp_stats: Label
var _insp_upgrade_btn: Button
var _insp_overclock_btn: Button
var _insp_repair_btn: Button
var _insp_remove_btn: Button

# Build Bar
var _build_bar: PanelContainer
var _build_status_lbl: Label
var _build_confirm_btn: Button
var _build_card_buttons: Dictionary = {}

# Modal & Toast
var _modal_backdrop: ColorRect
var _modal_title: Label
var _modal_body: VBoxContainer
var _active_modal_kind: String = ""

var _toast_panel: PanelContainer
var _toast_label: Label
var _toast_timer: float = 0.0
var _hud_scale_factor: float = 1.0
const UI_CFG_PATH := "user://ui_settings.cfg"


func _ready() -> void:
	layer = 10
	_load_ui_prefs()
	_build_ui()
	_apply_hud_zoom(_hud_scale_factor)

	GameState.sim.state_changed.connect(_refresh_all)
	GameState.sim.alert_raised.connect(_on_alert)
	GameState.sim.event_triggered.connect(_on_event_triggered)
	GameState.selection_changed.connect(_on_selection_changed)
	GameState.build_mode_changed.connect(_on_build_mode_changed)

	_refresh_all()


func _load_ui_prefs() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(UI_CFG_PATH) == OK:
		_hud_scale_factor = clampf(float(cfg.get_value("ui", "hud_scale", 1.15 if OS.has_feature("android") else 1.0)), 1.0, 1.5)
	else:
		_hud_scale_factor = 1.15 if OS.has_feature("android") else 1.0


func _save_ui_prefs() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("ui", "hud_scale", _hud_scale_factor)
	cfg.save(UI_CFG_PATH)


func _apply_hud_zoom(scale_val: float) -> void:
	_hud_scale_factor = clampf(scale_val, 1.0, 1.5)
	get_window().content_scale_factor = _hud_scale_factor
	_save_ui_prefs()


func _process(delta: float) -> void:
	if _toast_timer > 0.0:
		_toast_timer -= delta
		if _toast_timer <= 0.0 and _toast_panel != null:
			_toast_panel.visible = false


func _build_ui() -> void:
	var root := Control.new()
	root.name = "HudRoot"
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)

	_build_top_bar(root)
	_build_left_dock(root)
	_build_mission_card(root)
	_build_raid_banner(root)
	_build_inspector_panel(root)
	_build_bottom_build_bar(root)
	_build_toast_banner(root)
	_build_modal_overlay(root)


func _build_top_bar(root: Control) -> void:
	var top := PanelContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 6
	top.offset_right = -6
	top.offset_top = 6
	top.offset_bottom = 58
	top.add_theme_stylebox_override("panel", ThemeFactory.make_panel_style(ThemeFactory.BG_OBSIDIAN, ThemeFactory.BORDER_DARK, 8, 1, 5))
	root.add_child(top)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 5)
	top.add_child(hbox)

	var logo := TextureRect.new()
	logo.texture = load("res://assets/icons/app_icon.png")
	logo.custom_minimum_size = Vector2(30, 30)
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hbox.add_child(logo)

	_sector_btn = Button.new()
	_sector_btn.text = "SECTOR I"
	_sector_btn.custom_minimum_size = Vector2(90, 34)
	ThemeFactory.style_button(_sector_btn, "orange", 11)
	_sector_btn.pressed.connect(open_sectors_modal)
	hbox.add_child(_sector_btn)

	var resources := [
		["credits", "res://assets/icons/icon_credits.svg", ThemeFactory.TEXT_GOLD],
		["power", "res://assets/icons/icon_power.svg", ThemeFactory.TEXT_ORANGE],
		["water", "res://assets/icons/icon_water.svg", ThemeFactory.TEXT_CYAN],
		["food", "res://assets/icons/icon_food.svg", ThemeFactory.TEXT_GREEN],
		["minerals", "res://assets/icons/icon_minerals.svg", Color(0.84, 0.84, 0.88)],
		["research", "res://assets/icons/icon_research.svg", ThemeFactory.TEXT_VIOLET],
		["population", "res://assets/icons/icon_population.svg", ThemeFactory.TEXT_PRIMARY],
		["defense", "res://assets/icons/icon_defense.svg", ThemeFactory.TEXT_CRIMSON],
	]
	for r in resources:
		hbox.add_child(_make_resource_pill(str(r[0]), str(r[1]), r[2] as Color))

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(spacer)

	_clock_label = Label.new()
	_clock_label.text = "D01 06:00"
	_clock_label.add_theme_font_size_override("font_size", 11)
	_clock_label.add_theme_color_override("font_color", ThemeFactory.TEXT_MUTED)
	hbox.add_child(_clock_label)

	for sd in [["II", 0], ["1X", 1], ["2X", 2], ["3X", 3]]:
		var sb := Button.new()
		sb.text = str(sd[0])
		sb.custom_minimum_size = Vector2(30, 32)
		ThemeFactory.style_button(sb, "default", 11)
		var spd: int = int(sd[1])
		sb.pressed.connect(func(): GameState.sim.set_speed(spd))
		hbox.add_child(sb)
		_speed_buttons.append(sb)

	var rec_btn := Button.new()
	rec_btn.icon = load("res://assets/icons/icon_recenter.svg")
	rec_btn.custom_minimum_size = Vector2(32, 32)
	rec_btn.tooltip_text = "Recenter Camera"
	ThemeFactory.style_button(rec_btn, "orange", 11)
	rec_btn.pressed.connect(func(): recenter_requested.emit())
	hbox.add_child(rec_btn)


func _make_resource_pill(key: String, icon_path: String, accent: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", ThemeFactory.make_panel_style(ThemeFactory.BG_CARD, ThemeFactory.BORDER_DARK, 6, 1, 4))
	p.custom_minimum_size = Vector2(78, 38)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 4)
	p.add_child(hb)

	var ico := TextureRect.new()
	ico.texture = load(icon_path)
	ico.custom_minimum_size = Vector2(16, 16)
	ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hb.add_child(ico)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", -3)
	var val := Label.new()
	val.text = "0"
	val.add_theme_font_size_override("font_size", 12)
	val.add_theme_color_override("font_color", accent)
	var rate := Label.new()
	rate.text = "+0/m"
	rate.add_theme_font_size_override("font_size", 9)
	rate.add_theme_color_override("font_color", ThemeFactory.TEXT_MUTED)
	vb.add_child(val)
	vb.add_child(rate)
	hb.add_child(vb)

	_res_labels[key] = val
	_rate_labels[key] = rate
	return p


func _build_left_dock(root: Control) -> void:
	var rail := PanelContainer.new()
	rail.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	rail.offset_left = 6
	rail.offset_right = 112
	rail.offset_top = -152
	rail.offset_bottom = 152
	rail.add_theme_stylebox_override("panel", ThemeFactory.make_panel_style(ThemeFactory.BG_OBSIDIAN, ThemeFactory.BORDER_DARK, 10, 1, 6))
	root.add_child(rail)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	rail.add_child(vb)

	_nav_build_btn = _make_dock_btn("BUILD", "res://assets/icons/icon_build.svg", "orange")
	_nav_build_btn.pressed.connect(_on_toggle_build_bar)
	vb.add_child(_nav_build_btn)

	_nav_tech_btn = _make_dock_btn("TECH", "res://assets/icons/icon_research.svg", "violet")
	_nav_tech_btn.pressed.connect(open_research_modal)
	vb.add_child(_nav_tech_btn)

	_nav_ops_btn = _make_dock_btn("OPS", "res://assets/icons/icon_ops.svg", "crimson")
	_nav_ops_btn.pressed.connect(open_ops_modal)
	vb.add_child(_nav_ops_btn)

	_nav_sector_btn = _make_dock_btn("SECTORS", "res://assets/icons/icon_sectors.svg", "cyan")
	_nav_sector_btn.pressed.connect(open_sectors_modal)
	vb.add_child(_nav_sector_btn)

	var b_emp := _make_dock_btn("EMPIRE", "res://assets/icons/icon_empire.svg", "default")
	b_emp.pressed.connect(open_empire_modal)
	vb.add_child(b_emp)

	var b_sys := _make_dock_btn("SYSTEM", "res://assets/icons/icon_settings.svg", "default")
	b_sys.pressed.connect(open_settings_modal)
	vb.add_child(b_sys)


func _make_dock_btn(label_text: String, icon_path: String, accent: String) -> Button:
	var b := Button.new()
	b.text = " " + label_text
	b.icon = load(icon_path)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(94, 42)
	b.expand_icon = false
	ThemeFactory.style_button(b, accent, 12)
	return b


func _build_mission_card(root: Control) -> void:
	_mission_panel = PanelContainer.new()
	_mission_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_mission_panel.offset_left = -295
	_mission_panel.offset_right = -8
	_mission_panel.offset_top = 66
	_mission_panel.offset_bottom = 200
	_mission_panel.add_theme_stylebox_override("panel", ThemeFactory.make_panel_style(ThemeFactory.BG_PANEL, ThemeFactory.BORDER_ORANGE, 10, 1, 10))
	root.add_child(_mission_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	_mission_panel.add_child(vb)

	_mission_stage_lbl = Label.new()
	_mission_stage_lbl.text = "STAGE I — IGNITE THE FOUNDRY"
	_mission_stage_lbl.add_theme_font_size_override("font_size", 11)
	_mission_stage_lbl.add_theme_color_override("font_color", ThemeFactory.TEXT_ORANGE)
	vb.add_child(_mission_stage_lbl)

	_mission_goal_lbl = Label.new()
	_mission_goal_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_mission_goal_lbl.add_theme_font_size_override("font_size", 12)
	_mission_goal_lbl.add_theme_color_override("font_color", ThemeFactory.TEXT_PRIMARY)
	vb.add_child(_mission_goal_lbl)

	_mission_prog_bar = ProgressBar.new()
	_mission_prog_bar.min_value = 0.0
	_mission_prog_bar.max_value = 100.0
	_mission_prog_bar.show_percentage = false
	_mission_prog_bar.custom_minimum_size = Vector2(0, 8)
	var bg_sb := StyleBoxFlat.new()
	bg_sb.bg_color = ThemeFactory.BG_OBSIDIAN
	bg_sb.set_corner_radius_all(4)
	var fg_sb := StyleBoxFlat.new()
	fg_sb.bg_color = ThemeFactory.BORDER_ORANGE
	fg_sb.set_corner_radius_all(4)
	_mission_prog_bar.add_theme_stylebox_override("background", bg_sb)
	_mission_prog_bar.add_theme_stylebox_override("fill", fg_sb)
	vb.add_child(_mission_prog_bar)

	_mission_prog_lbl = Label.new()
	_mission_prog_lbl.add_theme_font_size_override("font_size", 11)
	_mission_prog_lbl.add_theme_color_override("font_color", ThemeFactory.TEXT_MUTED)
	vb.add_child(_mission_prog_lbl)

	_mission_claim_btn = Button.new()
	_mission_claim_btn.text = "CLAIM MILESTONE REWARD"
	_mission_claim_btn.custom_minimum_size = Vector2(0, 32)
	_mission_claim_btn.visible = false
	ThemeFactory.style_button(_mission_claim_btn, "orange_solid", 12)
	_mission_claim_btn.pressed.connect(func(): GameState.sim.claim_current_stage_reward())
	vb.add_child(_mission_claim_btn)


func _build_raid_banner(root: Control) -> void:
	_raid_banner = PanelContainer.new()
	_raid_banner.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_raid_banner.offset_left = -220
	_raid_banner.offset_right = 220
	_raid_banner.offset_top = 66
	_raid_banner.offset_bottom = 114
	_raid_banner.visible = false
	_raid_banner.add_theme_stylebox_override("panel", ThemeFactory.make_panel_style(Color(0.24, 0.04, 0.06, 0.96), ThemeFactory.BORDER_CRIMSON, 8, 2, 8))
	root.add_child(_raid_banner)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	_raid_banner.add_child(hb)

	_raid_lbl = Label.new()
	_raid_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_raid_lbl.add_theme_font_size_override("font_size", 12)
	_raid_lbl.add_theme_color_override("font_color", Color(1.0, 0.88, 0.88))
	hb.add_child(_raid_lbl)

	var boost_btn := Button.new()
	boost_btn.text = "OVERCHARGE (-150 Cr)"
	ThemeFactory.style_button(boost_btn, "orange_solid", 11)
	boost_btn.pressed.connect(func():
		var r := GameState.sim.trigger_preemptive_defense_boost()
		if not bool(r["ok"]):
			_on_alert("Cannot Overcharge", str(r["reason"]), "warning")
	)
	hb.add_child(boost_btn)


func _build_inspector_panel(root: Control) -> void:
	_inspector_panel = PanelContainer.new()
	_inspector_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_inspector_panel.offset_left = -310
	_inspector_panel.offset_right = -8
	_inspector_panel.offset_top = 66
	_inspector_panel.offset_bottom = 418
	_inspector_panel.visible = false
	_inspector_panel.add_theme_stylebox_override("panel", ThemeFactory.make_panel_style(ThemeFactory.BG_PANEL, ThemeFactory.BORDER_ORANGE, 10, 1, 12))
	root.add_child(_inspector_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	_inspector_panel.add_child(vb)

	var head := HBoxContainer.new()
	var tvb := VBoxContainer.new()
	tvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_insp_title = Label.new()
	_insp_title.add_theme_font_size_override("font_size", 16)
	_insp_title.add_theme_color_override("font_color", ThemeFactory.TEXT_PRIMARY)
	_insp_sub = Label.new()
	_insp_sub.add_theme_font_size_override("font_size", 11)
	_insp_sub.add_theme_color_override("font_color", ThemeFactory.TEXT_ORANGE)
	tvb.add_child(_insp_title)
	tvb.add_child(_insp_sub)
	head.add_child(tvb)

	var close_btn := Button.new()
	close_btn.text = "X"
	close_btn.custom_minimum_size = Vector2(30, 30)
	ThemeFactory.style_button(close_btn, "default", 12)
	close_btn.pressed.connect(func(): GameState.select_pad(""))
	head.add_child(close_btn)
	vb.add_child(head)

	_insp_status = Label.new()
	_insp_status.add_theme_font_size_override("font_size", 12)
	vb.add_child(_insp_status)

	_insp_desc = Label.new()
	_insp_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_insp_desc.add_theme_font_size_override("font_size", 11)
	_insp_desc.add_theme_color_override("font_color", ThemeFactory.TEXT_MUTED)
	vb.add_child(_insp_desc)

	var sep := HSeparator.new()
	vb.add_child(sep)

	_insp_stats = Label.new()
	_insp_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_insp_stats.add_theme_font_size_override("font_size", 12)
	_insp_stats.add_theme_color_override("font_color", ThemeFactory.TEXT_PRIMARY)
	vb.add_child(_insp_stats)

	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(sp)

	_insp_upgrade_btn = Button.new()
	_insp_upgrade_btn.custom_minimum_size = Vector2(0, 38)
	ThemeFactory.style_button(_insp_upgrade_btn, "orange_solid", 13)
	_insp_upgrade_btn.pressed.connect(_on_upgrade_pressed)
	vb.add_child(_insp_upgrade_btn)

	var row2 := HBoxContainer.new()
	row2.add_theme_constant_override("separation", 6)
	_insp_overclock_btn = Button.new()
	_insp_overclock_btn.text = "OVERCLOCK"
	_insp_overclock_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_insp_overclock_btn.custom_minimum_size = Vector2(0, 34)
	ThemeFactory.style_button(_insp_overclock_btn, "orange", 11)
	_insp_overclock_btn.pressed.connect(func(): GameState.sim.toggle_overclock(GameState.selected_pad_id))
	row2.add_child(_insp_overclock_btn)

	_insp_repair_btn = Button.new()
	_insp_repair_btn.text = "REPAIR"
	_insp_repair_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_insp_repair_btn.custom_minimum_size = Vector2(0, 34)
	ThemeFactory.style_button(_insp_repair_btn, "green", 11)
	_insp_repair_btn.pressed.connect(func():
		var r := GameState.sim.repair_building(GameState.selected_pad_id)
		if not bool(r["ok"]):
			_on_alert("Repair Failed", str(r["reason"]), "warning")
	)
	row2.add_child(_insp_repair_btn)
	vb.add_child(row2)

	_insp_remove_btn = Button.new()
	_insp_remove_btn.text = "DECOMMISSION (50% REFUND)"
	_insp_remove_btn.custom_minimum_size = Vector2(0, 32)
	ThemeFactory.style_button(_insp_remove_btn, "crimson", 11)
	_insp_remove_btn.pressed.connect(func():
		if not GameState.selected_pad_id.is_empty():
			GameState.sim.remove_building(GameState.selected_pad_id)
			GameState.select_pad("")
	)
	vb.add_child(_insp_remove_btn)


func _build_bottom_build_bar(root: Control) -> void:
	_build_bar = PanelContainer.new()
	_build_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_build_bar.offset_left = 120
	_build_bar.offset_right = -10
	_build_bar.offset_top = -126
	_build_bar.offset_bottom = -8
	_build_bar.visible = false
	_build_bar.add_theme_stylebox_override("panel", ThemeFactory.make_panel_style(ThemeFactory.BG_OBSIDIAN, ThemeFactory.BORDER_ORANGE, 10, 1, 8))
	root.add_child(_build_bar)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	_build_bar.add_child(vb)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 8)
	_build_status_lbl = Label.new()
	_build_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_build_status_lbl.add_theme_font_size_override("font_size", 12)
	_build_status_lbl.add_theme_color_override("font_color", ThemeFactory.TEXT_ORANGE)
	top_row.add_child(_build_status_lbl)

	_build_confirm_btn = Button.new()
	_build_confirm_btn.text = "CONSTRUCT FACILITY"
	_build_confirm_btn.custom_minimum_size = Vector2(168, 32)
	ThemeFactory.style_button(_build_confirm_btn, "orange_solid", 12)
	_build_confirm_btn.pressed.connect(_on_confirm_build_pressed)
	top_row.add_child(_build_confirm_btn)

	var cancel_btn := Button.new()
	cancel_btn.text = "CANCEL"
	cancel_btn.custom_minimum_size = Vector2(76, 32)
	ThemeFactory.style_button(cancel_btn, "crimson", 12)
	cancel_btn.pressed.connect(func(): GameState.cancel_build_mode())
	top_row.add_child(cancel_btn)
	vb.add_child(top_row)

	var scroll := ScrollContainer.new()
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.custom_minimum_size = Vector2(0, 62)
	vb.add_child(scroll)

	var cards := HBoxContainer.new()
	cards.add_theme_constant_override("separation", 6)
	scroll.add_child(cards)

	for type_id in BuildingCatalog.BUILD_MENU_ORDER:
		var def := BuildingCatalog.get_def(type_id)
		var cost: Dictionary = def["cost"]
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(138, 56)
		btn.text = "%s\n%d Cr | %d Min" % [str(def["name"]), int(cost["credits"]), int(cost["minerals"])]
		ThemeFactory.style_button(btn, "default", 11)
		var tid := type_id
		btn.pressed.connect(func(): GameState.enter_build_mode(tid))
		cards.add_child(btn)
		_build_card_buttons[type_id] = btn


func _build_toast_banner(root: Control) -> void:
	_toast_panel = PanelContainer.new()
	_toast_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_panel.offset_left = -240
	_toast_panel.offset_right = 240
	_toast_panel.offset_top = 122
	_toast_panel.offset_bottom = 160
	_toast_panel.visible = false
	_toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_panel.add_theme_stylebox_override("panel", ThemeFactory.make_panel_style(ThemeFactory.BG_OBSIDIAN, ThemeFactory.BORDER_ORANGE, 8, 1, 8))
	root.add_child(_toast_panel)

	_toast_label = Label.new()
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.add_theme_font_size_override("font_size", 12)
	_toast_label.add_theme_color_override("font_color", ThemeFactory.TEXT_PRIMARY)
	_toast_panel.add_child(_toast_label)


func _build_modal_overlay(root: Control) -> void:
	_modal_backdrop = ColorRect.new()
	_modal_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_backdrop.color = Color(0.02, 0.02, 0.03, 0.78)
	_modal_backdrop.visible = false
	root.add_child(_modal_backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_backdrop.add_child(center)

	var box := PanelContainer.new()
	box.custom_minimum_size = Vector2(640, 400)
	box.add_theme_stylebox_override("panel", ThemeFactory.make_panel_style(ThemeFactory.BG_OBSIDIAN, ThemeFactory.BORDER_ORANGE, 12, 1, 14))
	center.add_child(box)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	box.add_child(vb)

	var head := HBoxContainer.new()
	_modal_title = Label.new()
	_modal_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_modal_title.add_theme_font_size_override("font_size", 18)
	_modal_title.add_theme_color_override("font_color", ThemeFactory.TEXT_ORANGE)
	head.add_child(_modal_title)

	var close_b := Button.new()
	close_b.text = "CLOSE"
	close_b.custom_minimum_size = Vector2(80, 34)
	ThemeFactory.style_button(close_b, "crimson", 12)
	close_b.pressed.connect(_close_modal)
	head.add_child(close_b)
	vb.add_child(head)

	vb.add_child(HSeparator.new())

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(scroll)

	_modal_body = VBoxContainer.new()
	_modal_body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_modal_body.add_theme_constant_override("separation", 8)
	scroll.add_child(_modal_body)


func _close_modal() -> void:
	_modal_backdrop.visible = false
	_active_modal_kind = ""


func _open_modal(title: String, kind: String) -> void:
	_modal_title.text = title
	_active_modal_kind = kind
	for c in _modal_body.get_children():
		c.queue_free()
	_modal_backdrop.visible = true


# =============================================================================
# LIVE UI REFRESH
# =============================================================================
func _refresh_all() -> void:
	var s := GameState.sim
	var sec := SectorData.get_sector(s.active_sector_id)
	_sector_btn.text = str(sec["code"])

	_set_pill("credits", _fmt(s.credits), _fmt_rate(float(s.rates["credits"])))
	_set_pill("power", "%+.0f" % s.power_net, "%d/%d MW" % [int(s.power_produced), int(s.power_consumed)], s.power_net >= 0.0)
	_set_pill("water", _fmt(s.water), _fmt_rate(float(s.rates["water"])), float(s.rates["water"]) >= 0.0)
	_set_pill("food", _fmt(s.food), _fmt_rate(float(s.rates["food"])), float(s.rates["food"]) >= 0.0)
	_set_pill("minerals", _fmt(s.minerals), _fmt_rate(float(s.rates["minerals"])))
	_set_pill("research", _fmt(s.research), _fmt_rate(float(s.rates["research"])))
	_set_pill("population", "%d/%d" % [int(s.population), s.housing_capacity], "OVERCAP!" if s.overcrowded else ("Morale %d%%" % int(s.morale)), not s.overcrowded)
	_set_pill("defense", "%d DEF" % int(round(s.defense_rating)), "Threat %d%%" % int(round(s.threat_level)), s.threat_level < 75.0)

	var hr := int(floor(s.hour))
	var mn := int(floor((s.hour - float(hr)) * 60.0))
	_clock_label.text = "D%02d %02d:%02d" % [s.day, hr, mn]

	for i in range(_speed_buttons.size()):
		ThemeFactory.style_button(_speed_buttons[i], "orange_solid" if i == s.sim_speed else "default", 11)

	# Dynamic dock notifications
	var aff_tech := s.count_affordable_techs()
	_nav_tech_btn.text = " TECH (%d)" % aff_tech if aff_tech > 0 else " TECH"
	_nav_ops_btn.text = " OPS (%ds)" % int(ceil(float(s.active_op["remaining"]))) if not s.active_op.is_empty() else " OPS"
	_nav_sector_btn.text = " SECTORS %d/5" % s.unlocked_sectors.size()

	# Mission Card
	var st := s.get_current_stage_status()
	_mission_stage_lbl.text = str(st["title"])
	_mission_goal_lbl.text = str(st["goal_text"])
	_mission_prog_bar.value = float(st["progress"]) * 100.0
	_mission_prog_lbl.text = str(st["progress_text"])
	_mission_claim_btn.visible = bool(st["ready"])
	_mission_panel.visible = not _inspector_panel.visible

	# Raid Banner
	_raid_banner.visible = s.raid_active
	if s.raid_active:
		_raid_lbl.text = "RAID: %s (%ds)  |  ATK %d vs DEF %d" % [s.raid_faction, int(ceil(s.raid_timer)), int(round(s.raid_strength)), int(round(s.defense_rating))]

	if _inspector_panel.visible:
		_refresh_inspector()
	if _build_bar.visible:
		_refresh_build_bar()


func _set_pill(key: String, val_text: String, sub_text: String, positive: bool = true) -> void:
	if _res_labels.has(key):
		(_res_labels[key] as Label).text = val_text
	if _rate_labels.has(key):
		var rl: Label = _rate_labels[key]
		rl.text = sub_text
		rl.add_theme_color_override("font_color", ThemeFactory.TEXT_MUTED if positive else ThemeFactory.TEXT_CRIMSON)


func _fmt(v: float) -> String:
	if v >= 10000.0:
		return "%.1fK" % (v / 1000.0)
	return str(int(round(v)))


func _fmt_rate(r: float) -> String:
	return "%+.0f/m" % r


# =============================================================================
# INSPECTOR & BUILD BAR
# =============================================================================
func _on_selection_changed(pad_id: String) -> void:
	var bmap := GameState.sim.get_active_buildings()
	if pad_id.is_empty() or not bmap.has(pad_id):
		_inspector_panel.visible = false
		_mission_panel.visible = true
		return
	_inspector_panel.visible = true
	_mission_panel.visible = false
	_refresh_inspector()


func _refresh_inspector() -> void:
	var pid := GameState.selected_pad_id
	var bmap := GameState.sim.get_active_buildings()
	if pid.is_empty() or not bmap.has(pid):
		_inspector_panel.visible = false
		_mission_panel.visible = true
		return
	var b: BuildingInstance = bmap[pid]
	var def := b.get_def()
	var max_lvl := GameState.sim.get_max_building_level()

	_insp_title.text = b.get_display_name()
	_insp_sub.text = "LEVEL %d / %d  •  %s" % [b.level, max_lvl, str(def["category"]).to_upper()]
	_insp_status.text = "STATUS: %s  (HP %d%%)" % [b.get_state_label(), int(round(b.health))]
	_insp_status.add_theme_color_override("font_color", ThemeFactory.TEXT_CRIMSON if b.health < 99.0 else ThemeFactory.TEXT_GREEN)
	_insp_desc.text = str(def["description"])

	var mult := BuildingCatalog.get_level_multiplier(b.level) * (1.35 if b.overclocked else 1.0)
	var lines: Array[String] = []
	if float(def["power_output"]) > 0.0:
		lines.append("Power Output: +%.0f MW" % (float(def["power_output"]) * mult))
	if float(def["power_demand"]) > 0.0:
		lines.append("Power Demand: -%.0f MW" % (float(def["power_demand"]) * (1.0 + 0.35 * float(b.level - 1)) * (1.35 if b.overclocked else 1.0)))
	if int(def["housing"]) > 0:
		lines.append("Housing Cap: +%d Citizens" % int(round(float(def["housing"]) * mult)))
	if float(def["defense"]) > 0.0:
		lines.append("Defense Rating: +%.0f" % (float(def["defense"]) * mult))
	var prod: Dictionary = def["production"]
	for k in ["credits", "minerals", "water", "food", "research"]:
		if float(prod.get(k, 0.0)) > 0.0:
			lines.append("%s: +%.0f / min" % [k.capitalize(), float(prod[k]) * mult])
	_insp_stats.text = "\n".join(lines)

	var upg := GameState.sim.can_upgrade_building(pid)
	if bool(upg["ok"]):
		var c: Dictionary = upg["cost"]
		_insp_upgrade_btn.text = "UPGRADE LV %d  (%d Cr | %d Min)" % [b.level + 1, int(c["credits"]), int(c["minerals"])]
		_insp_upgrade_btn.disabled = false
	else:
		_insp_upgrade_btn.text = str(upg["reason"])
		_insp_upgrade_btn.disabled = true

	_insp_overclock_btn.text = "OVERCLOCK: ON" if b.overclocked else "OVERCLOCK (+35%)"
	_insp_repair_btn.visible = b.health < 99.0
	_insp_remove_btn.visible = bool(def.get("removable", true))


func _on_upgrade_pressed() -> void:
	if GameState.selected_pad_id.is_empty():
		return
	var r := GameState.sim.upgrade_building(GameState.selected_pad_id)
	if not bool(r["ok"]):
		_on_alert("Cannot Upgrade", str(r["reason"]), "warning")


func _on_toggle_build_bar() -> void:
	if GameState.build_mode_active:
		GameState.cancel_build_mode()
	else:
		GameState.enter_build_mode(BuildingCatalog.BUILD_MENU_ORDER[0])


func _on_build_mode_changed(active: bool, _type_id: String, _pad_id: String) -> void:
	_build_bar.visible = active
	if active:
		_refresh_build_bar()


func _refresh_build_bar() -> void:
	var tid := GameState.build_type_id
	var pid := GameState.build_preview_pad_id
	for k in _build_card_buttons:
		var btn: Button = _build_card_buttons[k]
		var def := BuildingCatalog.get_def(k)
		var locked := not GameState.sim.has_tech(str(def.get("required_tech", "")))
		ThemeFactory.style_button(btn, "orange_solid" if k == tid else ("crimson" if locked else "default"), 11)
	if pid.is_empty():
		_build_status_lbl.text = "Sector pads are full! Unlock a new Sector on the Sector Map."
		_build_confirm_btn.disabled = true
	else:
		var chk := GameState.sim.can_place_building(pid, tid)
		var pad := SectorData.get_pad(pid)
		var def := BuildingCatalog.get_def(tid)
		_build_status_lbl.text = "%s -> %s  (%s)" % [str(def["name"]), str(pad["label"]), str(chk["reason"])]
		_build_confirm_btn.disabled = not bool(chk["ok"])


func _on_confirm_build_pressed() -> void:
	var r := GameState.confirm_build()
	if not bool(r["ok"]):
		_on_alert("Cannot Build", str(r["reason"]), "warning")


# =============================================================================
# MODAL 1: RESEARCH & DEVELOPMENT TREE (12 TECHNOLOGIES)
# =============================================================================
func open_research_modal() -> void:
	_open_modal("RESEARCH & DEVELOPMENT  (Available: %d Res | %d Cr)" % [int(GameState.sim.research), int(GameState.sim.credits)], "research")
	var branches := ["Power & Grid", "Civic & Industry", "Defense & Ops", "Experimental"]
	for br in branches:
		var hdr := Label.new()
		hdr.text = br.to_upper()
		hdr.add_theme_font_size_override("font_size", 12)
		hdr.add_theme_color_override("font_color", ThemeFactory.TEXT_VIOLET)
		_modal_body.add_child(hdr)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		_modal_body.add_child(row)

		for t in TechCatalog.TECHS:
			if str(t["branch"]) != br:
				continue
			var tid: String = str(t["id"])
			var owned := GameState.sim.unlocked_techs.has(tid)
			var chk := GameState.sim.can_research_tech(tid)
			var card := PanelContainer.new()
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var brd := ThemeFactory.BORDER_GREEN if owned else (ThemeFactory.BORDER_VIOLET if bool(chk["ok"]) else ThemeFactory.BORDER_DARK)
			card.add_theme_stylebox_override("panel", ThemeFactory.make_panel_style(ThemeFactory.BG_CARD, brd, 8, 1, 8))
			row.add_child(card)

			var cvb := VBoxContainer.new()
			cvb.add_theme_constant_override("separation", 4)
			card.add_child(cvb)

			var nm := Label.new()
			nm.text = str(t["name"])
			nm.add_theme_font_size_override("font_size", 13)
			nm.add_theme_color_override("font_color", ThemeFactory.TEXT_GREEN if owned else ThemeFactory.TEXT_PRIMARY)
			cvb.add_child(nm)

			var ds := Label.new()
			ds.text = str(t["description"])
			ds.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			ds.add_theme_font_size_override("font_size", 10)
			ds.add_theme_color_override("font_color", ThemeFactory.TEXT_MUTED)
			cvb.add_child(ds)

			var btn := Button.new()
			if owned:
				btn.text = "UNLOCKED"
				btn.disabled = true
				ThemeFactory.style_button(btn, "green", 11)
			else:
				var c: Dictionary = t["cost"]
				btn.text = "%d Res | %d Cr" % [int(c["research"]), int(c["credits"])]
				btn.disabled = not bool(chk["ok"])
				ThemeFactory.style_button(btn, "violet" if bool(chk["ok"]) else "default", 11)
				btn.pressed.connect(func():
					GameState.sim.unlock_tech(tid)
					open_research_modal()
				)
			cvb.add_child(btn)


# =============================================================================
# MODAL 2: COVERT OPERATIONS (WITH BESPOKE OPS BANNER ARTWORK)
# =============================================================================
func open_ops_modal() -> void:
	_open_modal("SHADOW OPERATIONS COMMAND", "ops")

	var banner := TextureRect.new()
	banner.texture = load("res://assets/textures/ops_banner.png")
	banner.custom_minimum_size = Vector2(0, 140)
	banner.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	banner.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	_modal_body.add_child(banner)

	if not GameState.sim.active_op.is_empty():
		var op := GameState.sim.active_op
		var act := Label.new()
		act.text = "ACTIVE OPERATION: %s — %d seconds remaining (Success Chance: %d%%)" % [str(op["name"]), int(ceil(float(op["remaining"]))), int(round(float(op["success_chance"])))]
		act.add_theme_font_size_override("font_size", 13)
		act.add_theme_color_override("font_color", ThemeFactory.TEXT_ORANGE)
		_modal_body.add_child(act)

	for op in OpsAndEventsCatalog.OPERATIONS:
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", ThemeFactory.make_panel_style(ThemeFactory.BG_CARD, ThemeFactory.BORDER_DARK, 8, 1, 10))
		_modal_body.add_child(card)

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		card.add_child(hb)

		var lvb := VBoxContainer.new()
		lvb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var title := Label.new()
		var chance := int(round(GameState.sim.get_op_success_chance(op)))
		title.text = "%s  [%s  •  %d%% SUCCESS]" % [str(op["name"]), str(op["risk_label"]), chance]
		title.add_theme_font_size_override("font_size", 13)
		title.add_theme_color_override("font_color", ThemeFactory.TEXT_PRIMARY)
		lvb.add_child(title)

		var desc := Label.new()
		desc.text = str(op["description"])
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.add_theme_font_size_override("font_size", 11)
		desc.add_theme_color_override("font_color", ThemeFactory.TEXT_MUTED)
		lvb.add_child(desc)

		var rw: Dictionary = op["rewards"]
		var rlbl := Label.new()
		rlbl.text = "Reward: +%d Cr | +%d Min | +%d Res" % [int(rw.get("credits", 0)), int(rw.get("minerals", 0)), int(rw.get("research", 0))]
		rlbl.add_theme_font_size_override("font_size", 11)
		rlbl.add_theme_color_override("font_color", ThemeFactory.TEXT_GOLD)
		lvb.add_child(rlbl)
		hb.add_child(lvb)

		var deploy := Button.new()
		deploy.text = "DEPLOY\n%d Cr" % int(op["cost_credits"])
		deploy.custom_minimum_size = Vector2(115, 52)
		var can_dep := GameState.sim.active_op.is_empty() and GameState.sim.credits >= float(op["cost_credits"])
		deploy.disabled = not can_dep
		ThemeFactory.style_button(deploy, "crimson" if can_dep else "default", 12)
		var oid: String = str(op["id"])
		deploy.pressed.connect(func():
			var res := GameState.sim.start_operation(oid)
			if bool(res["ok"]):
				_close_modal()
		)
		hb.add_child(deploy)


# =============================================================================
# MODAL 3: 5-SECTOR INTERACTIVE UNDERGROUND EMPIRE MAP
# =============================================================================
func open_sectors_modal() -> void:
	_open_modal("UNDERGROUND EMPIRE — 5 PLAYABLE SECTORS", "sectors")
	for s in SectorData.SECTORS:
		var sid: String = str(s["id"])
		var unlocked := GameState.sim.unlocked_sectors.has(sid)
		var is_active := GameState.sim.active_sector_id == sid
		var b_count: int = (GameState.sim.sector_buildings.get(sid, {}) as Dictionary).size()

		var card := PanelContainer.new()
		var brd := ThemeFactory.BORDER_ORANGE if is_active else (ThemeFactory.BORDER_CYAN if unlocked else ThemeFactory.BORDER_DARK)
		card.add_theme_stylebox_override("panel", ThemeFactory.make_panel_style(ThemeFactory.BG_CARD, brd, 8, 1, 10))
		_modal_body.add_child(card)

		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 10)
		card.add_child(hb)

		var vb := VBoxContainer.new()
		vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var nm := Label.new()
		nm.text = "%s — %s  %s" % [str(s["code"]), str(s["name"]), "(ACTIVE)" if is_active else ("(%d/15 Pads)" % b_count if unlocked else "(LOCKED)")]
		nm.add_theme_font_size_override("font_size", 14)
		nm.add_theme_color_override("font_color", ThemeFactory.TEXT_ORANGE if is_active else (ThemeFactory.TEXT_CYAN if unlocked else ThemeFactory.TEXT_MUTED))
		vb.add_child(nm)

		var sub := Label.new()
		sub.text = "%s  •  %s" % [str(s["bonus_text"]), str(s["description"])]
		sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sub.add_theme_font_size_override("font_size", 11)
		sub.add_theme_color_override("font_color", ThemeFactory.TEXT_MUTED)
		vb.add_child(sub)
		hb.add_child(vb)

		var act_btn := Button.new()
		act_btn.custom_minimum_size = Vector2(150, 48)
		if is_active:
			act_btn.text = "CURRENT SECTOR"
			act_btn.disabled = true
			ThemeFactory.style_button(act_btn, "orange", 11)
		elif unlocked:
			act_btn.text = "TRAVEL TO SECTOR"
			ThemeFactory.style_button(act_btn, "cyan", 12)
			act_btn.pressed.connect(func():
				GameState.switch_sector(sid)
				_close_modal()
			)
		else:
			var chk := GameState.sim.can_unlock_sector(sid)
			var uc: Dictionary = s["unlock_cost"]
			act_btn.text = "UNLOCK SECTOR\n%dCr %dM %dR" % [int(uc["credits"]), int(uc["minerals"]), int(uc["research"])] if bool(chk["ok"]) else str(chk["reason"])
			act_btn.disabled = not bool(chk["ok"])
			ThemeFactory.style_button(act_btn, "orange_solid" if bool(chk["ok"]) else "default", 11)
			act_btn.pressed.connect(func():
				var r := GameState.sim.unlock_sector(sid)
				if bool(r["ok"]):
					_close_modal()
			)
		hb.add_child(act_btn)


# =============================================================================
# MODAL 4: EMPIRE OVERVIEW & CAMPAIGN ROADMAP
# =============================================================================
func open_empire_modal() -> void:
	_open_modal("EMPIRE COMMAND OVERVIEW", "empire")
	var s := GameState.sim
	var stats := Label.new()
	stats.text = (
		"Sectors Controlled: %d / 5\n"
		+ "Empire Population: %d / %d Housing Cap\n"
		+ "Power Grid: %.0f MW Produced / %.0f MW Consumed (%.0f%% Efficiency)\n"
		+ "Defense Rating: %.0f  |  Raids Repelled: %d\n"
		+ "Technologies Unlocked: %d / %d\n"
		+ "Covert Operations Completed: %d\n"
		+ "Campaign Progress: Stage %d / 10"
	) % [
		s.unlocked_sectors.size(),
		int(s.population), s.housing_capacity,
		s.power_produced, s.power_consumed, s.grid_efficiency * 100.0,
		s.defense_rating, s.raids_repelled_count,
		s.unlocked_techs.size(), TechCatalog.TECHS.size(),
		s.ops_completed_count,
		mini(s.current_stage_index + 1, 10),
	]
	stats.add_theme_font_size_override("font_size", 13)
	stats.add_theme_color_override("font_color", ThemeFactory.TEXT_PRIMARY)
	_modal_body.add_child(stats)


# =============================================================================
# MODAL 5: SYSTEM / SETTINGS / SAVE-LOAD
# =============================================================================
func open_settings_modal() -> void:
	_open_modal("SYSTEM & GRAPHICS", "settings")

	var z_lbl := Label.new()
	z_lbl.text = "HUD ZOOM / TEXT SCALE  (CURRENT: %d%%)" % int(round(_hud_scale_factor * 100.0))
	z_lbl.add_theme_font_size_override("font_size", 12)
	z_lbl.add_theme_color_override("font_color", ThemeFactory.TEXT_ORANGE)
	_modal_body.add_child(z_lbl)

	var z_row := HBoxContainer.new()
	z_row.add_theme_constant_override("separation", 8)
	for zv in [1.0, 1.15, 1.30, 1.45]:
		var zb := Button.new()
		zb.text = "%d%%" % int(round(zv * 100.0))
		zb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		zb.custom_minimum_size = Vector2(0, 40)
		var is_cur := absf(_hud_scale_factor - zv) < 0.03
		ThemeFactory.style_button(zb, "orange_solid" if is_cur else "default", 13)
		var target_z: float = zv
		zb.pressed.connect(func():
			_apply_hud_zoom(target_z)
			open_settings_modal()
		)
		z_row.add_child(zb)
	_modal_body.add_child(z_row)

	var q_lbl := Label.new()
	q_lbl.text = "3D GRAPHICS QUALITY"
	q_lbl.add_theme_font_size_override("font_size", 12)
	q_lbl.add_theme_color_override("font_color", ThemeFactory.TEXT_ORANGE)
	_modal_body.add_child(q_lbl)

	var q_row := HBoxContainer.new()
	q_row.add_theme_constant_override("separation", 8)
	for prof in [GameState.QUALITY_LOW, GameState.QUALITY_MEDIUM, GameState.QUALITY_HIGH]:
		var b := Button.new()
		b.text = prof
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.custom_minimum_size = Vector2(0, 38)
		ThemeFactory.style_button(b, "orange" if GameState.quality_profile == prof else "default", 12)
		var p: String = prof
		b.pressed.connect(func():
			GameState.set_quality_profile(p)
			open_settings_modal()
		)
		q_row.add_child(b)
	_modal_body.add_child(q_row)

	var s_lbl := Label.new()
	s_lbl.text = "CAMPAIGN DATA"
	s_lbl.add_theme_font_size_override("font_size", 12)
	s_lbl.add_theme_color_override("font_color", ThemeFactory.TEXT_ORANGE)
	_modal_body.add_child(s_lbl)

	var s_row := HBoxContainer.new()
	s_row.add_theme_constant_override("separation", 8)
	var b_save := Button.new()
	b_save.text = "SAVE EMPIRE"
	b_save.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeFactory.style_button(b_save, "green", 12)
	b_save.pressed.connect(func():
		SaveManager.save_game(GameState.sim, SaveManager.MANUAL_SLOT)
		_on_alert("Saved", "Empire state saved to manual slot.", "success")
	)
	s_row.add_child(b_save)

	var b_load := Button.new()
	b_load.text = "LOAD MANUAL SAVE"
	b_load.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeFactory.style_button(b_load, "cyan", 12)
	b_load.pressed.connect(func():
		if GameState.load_slot(SaveManager.MANUAL_SLOT):
			_close_modal()
	)
	s_row.add_child(b_load)

	var b_new := Button.new()
	b_new.text = "NEW EMPIRE"
	b_new.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ThemeFactory.style_button(b_new, "crimson", 12)
	b_new.pressed.connect(func():
		GameState.start_new_campaign()
		_close_modal()
	)
	s_row.add_child(b_new)
	_modal_body.add_child(s_row)


# =============================================================================
# DYNAMIC CHOICE EVENT MODAL & TOASTS
# =============================================================================
func _on_event_triggered(evt: Dictionary) -> void:
	_open_modal("INCOMING TRANSMISSION: %s" % str(evt["title"]), "event")
	var body := Label.new()
	body.text = str(evt["body"])
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size", 14)
	body.add_theme_color_override("font_color", ThemeFactory.TEXT_PRIMARY)
	_modal_body.add_child(body)

	var choices: Array = evt["choices"]
	for i in range(choices.size()):
		var ch: Dictionary = choices[i]
		var btn := Button.new()
		btn.text = str(ch["label"])
		btn.custom_minimum_size = Vector2(0, 44)
		ThemeFactory.style_button(btn, "orange" if i == 0 else "default", 13)
		var idx := i
		btn.pressed.connect(func():
			var r := GameState.sim.resolve_event_choice(idx)
			if bool(r["ok"]):
				_close_modal()
			else:
				_on_alert("Cannot Choose", str(r["reason"]), "warning")
		)
		_modal_body.add_child(btn)


func _on_alert(title: String, message: String, severity: String) -> void:
	_toast_label.text = "%s — %s" % [title, message]
	var brd := ThemeFactory.BORDER_ORANGE
	if severity == "success":
		brd = ThemeFactory.BORDER_GREEN
	elif severity == "danger":
		brd = ThemeFactory.BORDER_CRIMSON
	_toast_panel.add_theme_stylebox_override("panel", ThemeFactory.make_panel_style(ThemeFactory.BG_OBSIDIAN, brd, 8, 1, 8))
	_toast_panel.visible = true
	_toast_timer = 4.5
