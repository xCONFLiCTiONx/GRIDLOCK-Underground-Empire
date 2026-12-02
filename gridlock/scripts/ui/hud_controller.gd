class_name HudController
extends CanvasLayer

## Landscape tactical command-center HUD for GRIDLOCK — Underground Empire.
## Clean, sleek, single-row tactical command UI.
## Features:
## - Top single-row telemetry bar with custom SVG icons & net rates
## - Simulation clock + Pause/1x/2x/3x speed controls + Recenter + Settings
## - Left vertical tactical navigation rail
## - Top-right Sector Status & Campaign Objective tracker (auto-hides when inspector is active)
## - Contextual Right Building Inspector (Level, Output, Upgrade, Decommission)
## - Contextual Bottom Build Catalog with explicit Confirm/Cancel & validation text
## - Settings & Save/Load modal + HUD Zoom scale controls (100% / 110% / 120%)

signal recenter_requested()

var _res_labels: Dictionary = {}
var _rate_labels: Dictionary = {}
var _clock_label: Label
var _speed_buttons: Array[Button] = []

# Panels
var _objective_panel: PanelContainer
var _obj_surplus_lbl: Label
var _obj_pop_lbl: Label
var _obj_cmd_lbl: Label
var _obj_status_badge: Label

var _inspector_panel: PanelContainer
var _insp_title: Label
var _insp_sub: Label
var _insp_status: Label
var _insp_desc: Label
var _insp_stats: Label
var _insp_upgrade_btn: Button
var _insp_remove_btn: Button

var _build_bar: PanelContainer
var _build_status_lbl: Label
var _build_confirm_btn: Button
var _build_card_buttons: Dictionary = {}

var _modal_backdrop: ColorRect
var _modal_title: Label
var _modal_body: VBoxContainer

var _toast_panel: PanelContainer
var _toast_label: Label
var _toast_timer: float = 0.0

var _nav_build_btn: Button
var _hud_scale_factor: float = 1.0


func _ready() -> void:
	layer = 10
	_build_ui()
	_apply_hud_zoom(_hud_scale_factor)

	GameState.sim.state_changed.connect(_refresh_all)
	GameState.sim.alert_raised.connect(_on_alert)
	GameState.selection_changed.connect(_on_selection_changed)
	GameState.build_mode_changed.connect(_on_build_mode_changed)

	_refresh_all()


func _apply_hud_zoom(scale_val: float) -> void:
	_hud_scale_factor = scale_val
	get_window().content_scale_factor = scale_val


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
	_build_left_rail(root)
	_build_objective_card(root)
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
	top.add_theme_stylebox_override("panel", ThemeFactory.make_panel_style(ThemeFactory.BG_OBSIDIAN, ThemeFactory.BORDER_STEEL, 4, 1, 6))
	root.add_child(top)

	var hbox := HBoxContainer.new()
	hbox.add_theme_constant_override("separation", 6)
	top.add_child(hbox)

	# Brand emblem pill
	var brand_box := HBoxContainer.new()
	brand_box.add_theme_constant_override("separation", 5)
	var logo := TextureRect.new()
	logo.texture = load("res://assets/icons/app_icon.svg")
	logo.custom_minimum_size = Vector2(26, 26)
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	brand_box.add_child(logo)

	var t_main := Label.new()
	t_main.text = "GRIDLOCK"
	t_main.add_theme_font_size_override("font_size", 14)
	t_main.add_theme_color_override("font_color", ThemeFactory.TEXT_PRIMARY)
	brand_box.add_child(t_main)
	hbox.add_child(brand_box)

	var div := ColorRect.new()
	div.custom_minimum_size = Vector2(1, 28)
	div.color = ThemeFactory.BORDER_STEEL
	hbox.add_child(div)

	# Resource telemetry pills
	var resources := [
		["credits", "res://assets/icons/icon_credits.svg", ThemeFactory.TEXT_AMBER],
		["power", "res://assets/icons/icon_power.svg", ThemeFactory.TEXT_CYAN],
		["water", "res://assets/icons/icon_water.svg", Color(0.28, 0.65, 1.0)],
		["food", "res://assets/icons/icon_food.svg", ThemeFactory.TEXT_GREEN],
		["minerals", "res://assets/icons/icon_minerals.svg", Color(0.75, 0.82, 0.90)],
		["population", "res://assets/icons/icon_population.svg", ThemeFactory.TEXT_PRIMARY],
	]
	for r in resources:
		var pill := _make_resource_pill(str(r[0]), str(r[1]), r[2] as Color)
		hbox.add_child(pill)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(spacer)

	# Simulation clock
	_clock_label = Label.new()
	_clock_label.text = "DAY 01  06:00"
	_clock_label.add_theme_font_size_override("font_size", 12)
	_clock_label.add_theme_color_override("font_color", ThemeFactory.TEXT_MUTED)
	hbox.add_child(_clock_label)

	# Speed buttons: Pause, 1x, 2x, 3x
	var speed_defs := [["II", 0], ["1X", 1], ["2X", 2], ["3X", 3]]
	for sd in speed_defs:
		var sb := Button.new()
		sb.text = str(sd[0])
		sb.custom_minimum_size = Vector2(34, 32)
		ThemeFactory.style_button(sb, "default", 12)
		var spd: int = int(sd[1])
		sb.pressed.connect(func(): GameState.sim.set_speed(spd))
		hbox.add_child(sb)
		_speed_buttons.append(sb)

	# Recenter Camera button
	var rec_btn := Button.new()
	rec_btn.icon = load("res://assets/icons/icon_recenter.svg")
	rec_btn.custom_minimum_size = Vector2(34, 32)
	rec_btn.tooltip_text = "Recenter Camera"
	ThemeFactory.style_button(rec_btn, "cyan", 12)
	rec_btn.pressed.connect(func(): recenter_requested.emit())
	hbox.add_child(rec_btn)


func _make_resource_pill(key: String, icon_path: String, accent: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", ThemeFactory.make_panel_style(Color(0.075, 0.105, 0.16, 0.9), ThemeFactory.BORDER_STEEL, 4, 1, 4))
	p.custom_minimum_size = Vector2(88, 38)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 4)
	p.add_child(hb)

	var ico := TextureRect.new()
	ico.texture = load(icon_path)
	ico.custom_minimum_size = Vector2(18, 18)
	ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	hb.add_child(ico)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", -3)
	var val := Label.new()
	val.text = "0"
	val.add_theme_font_size_override("font_size", 13)
	val.add_theme_color_override("font_color", accent)
	var rate := Label.new()
	rate.text = "+0/m"
	rate.add_theme_font_size_override("font_size", 10)
	rate.add_theme_color_override("font_color", ThemeFactory.TEXT_MUTED)
	vb.add_child(val)
	vb.add_child(rate)
	hb.add_child(vb)

	_res_labels[key] = val
	_rate_labels[key] = rate
	return p


func _build_left_rail(root: Control) -> void:
	var rail := PanelContainer.new()
	rail.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	rail.offset_left = 6
	rail.offset_right = 98
	rail.offset_top = -110
	rail.offset_bottom = 110
	rail.add_theme_stylebox_override("panel", ThemeFactory.make_panel_style(ThemeFactory.BG_OBSIDIAN, ThemeFactory.BORDER_STEEL, 4, 1, 5))
	root.add_child(rail)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	rail.add_child(vb)

	_nav_build_btn = _make_rail_button("BUILD", "res://assets/icons/icon_build.svg", "cyan")
	_nav_build_btn.pressed.connect(_on_toggle_build_bar)
	vb.add_child(_nav_build_btn)

	var b_manage := _make_rail_button("MANAGE", "res://assets/icons/icon_manage.svg", "default")
	b_manage.pressed.connect(_open_manage_modal)
	vb.add_child(b_manage)

	var b_sectors := _make_rail_button("SECTORS", "res://assets/icons/icon_sectors.svg", "default")
	b_sectors.pressed.connect(_open_sectors_modal)
	vb.add_child(b_sectors)

	var b_settings := _make_rail_button("SYSTEM", "res://assets/icons/icon_settings.svg", "default")
	b_settings.pressed.connect(_open_settings_modal)
	vb.add_child(b_settings)


func _make_rail_button(label_text: String, icon_path: String, accent: String) -> Button:
	var b := Button.new()
	b.text = " " + label_text
	b.icon = load(icon_path)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.custom_minimum_size = Vector2(86, 44)
	b.expand_icon = false
	ThemeFactory.style_button(b, accent, 12)
	return b


func _build_objective_card(root: Control) -> void:
	_objective_panel = PanelContainer.new()
	_objective_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	_objective_panel.offset_left = -250
	_objective_panel.offset_right = -6
	_objective_panel.offset_top = 66
	_objective_panel.offset_bottom = 196
	_objective_panel.add_theme_stylebox_override("panel", ThemeFactory.make_panel_style(ThemeFactory.BG_OBSIDIAN, ThemeFactory.BORDER_STEEL, 4, 1, 8))
	root.add_child(_objective_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	_objective_panel.add_child(vb)

	var hdr := HBoxContainer.new()
	var title := Label.new()
	title.text = "THE FOUNDRY"
	title.add_theme_font_size_override("font_size", 12)
	title.add_theme_color_override("font_color", ThemeFactory.TEXT_CYAN)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title)

	_obj_status_badge = Label.new()
	_obj_status_badge.text = "ONLINE"
	_obj_status_badge.add_theme_font_size_override("font_size", 11)
	_obj_status_badge.add_theme_color_override("font_color", ThemeFactory.TEXT_GREEN)
	hdr.add_child(_obj_status_badge)
	vb.add_child(hdr)

	var sub := Label.new()
	sub.text = "ACTIVE OBJECTIVE"
	sub.add_theme_font_size_override("font_size", 10)
	sub.add_theme_color_override("font_color", ThemeFactory.TEXT_AMBER)
	vb.add_child(sub)

	_obj_surplus_lbl = Label.new()
	_obj_surplus_lbl.add_theme_font_size_override("font_size", 11)
	_obj_pop_lbl = Label.new()
	_obj_pop_lbl.add_theme_font_size_override("font_size", 11)
	_obj_cmd_lbl = Label.new()
	_obj_cmd_lbl.add_theme_font_size_override("font_size", 11)
	vb.add_child(_obj_surplus_lbl)
	vb.add_child(_obj_pop_lbl)
	vb.add_child(_obj_cmd_lbl)


func _build_inspector_panel(root: Control) -> void:
	_inspector_panel = PanelContainer.new()
	_inspector_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_inspector_panel.offset_left = -270
	_inspector_panel.offset_right = -6
	_inspector_panel.offset_top = -310
	_inspector_panel.offset_bottom = -6
	_inspector_panel.visible = false
	_inspector_panel.add_theme_stylebox_override("panel", ThemeFactory.make_panel_style(ThemeFactory.BG_PANEL, ThemeFactory.BORDER_CYAN, 4, 1, 8))
	root.add_child(_inspector_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	_inspector_panel.add_child(vb)

	var hdr := HBoxContainer.new()
	_insp_title = Label.new()
	_insp_title.add_theme_font_size_override("font_size", 15)
	_insp_title.add_theme_color_override("font_color", ThemeFactory.TEXT_PRIMARY)
	_insp_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(_insp_title)

	var close_btn := Button.new()
	close_btn.text = "X"
	close_btn.custom_minimum_size = Vector2(30, 28)
	ThemeFactory.style_button(close_btn, "default", 11)
	close_btn.pressed.connect(func(): GameState.select_pad(""))
	hdr.add_child(close_btn)
	vb.add_child(hdr)

	var sub_row := HBoxContainer.new()
	_insp_sub = Label.new()
	_insp_sub.add_theme_font_size_override("font_size", 11)
	_insp_sub.add_theme_color_override("font_color", ThemeFactory.TEXT_MUTED)
	_insp_sub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_insp_status = Label.new()
	_insp_status.add_theme_font_size_override("font_size", 11)
	sub_row.add_child(_insp_sub)
	sub_row.add_child(_insp_status)
	vb.add_child(sub_row)

	_insp_desc = Label.new()
	_insp_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_insp_desc.add_theme_font_size_override("font_size", 11)
	_insp_desc.add_theme_color_override("font_color", ThemeFactory.TEXT_MUTED)
	vb.add_child(_insp_desc)

	var div := ColorRect.new()
	div.custom_minimum_size = Vector2(0, 1)
	div.color = ThemeFactory.BORDER_STEEL
	vb.add_child(div)

	_insp_stats = Label.new()
	_insp_stats.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_insp_stats.add_theme_font_size_override("font_size", 11)
	_insp_stats.add_theme_color_override("font_color", ThemeFactory.TEXT_PRIMARY)
	_insp_stats.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(_insp_stats)

	_insp_upgrade_btn = Button.new()
	_insp_upgrade_btn.custom_minimum_size = Vector2(0, 38)
	ThemeFactory.style_button(_insp_upgrade_btn, "cyan", 12)
	_insp_upgrade_btn.pressed.connect(_on_upgrade_pressed)
	vb.add_child(_insp_upgrade_btn)

	_insp_remove_btn = Button.new()
	_insp_remove_btn.text = "DECOMMISSION (50% REFUND)"
	_insp_remove_btn.custom_minimum_size = Vector2(0, 32)
	ThemeFactory.style_button(_insp_remove_btn, "red", 10)
	_insp_remove_btn.pressed.connect(_on_remove_pressed)
	vb.add_child(_insp_remove_btn)


func _build_bottom_build_bar(root: Control) -> void:
	_build_bar = PanelContainer.new()
	_build_bar.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_build_bar.offset_left = 106
	_build_bar.offset_right = -6
	_build_bar.offset_top = -135
	_build_bar.offset_bottom = -6
	_build_bar.visible = false
	_build_bar.add_theme_stylebox_override("panel", ThemeFactory.make_panel_style(ThemeFactory.BG_OBSIDIAN, ThemeFactory.BORDER_CYAN, 4, 1, 8))
	root.add_child(_build_bar)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	_build_bar.add_child(vb)

	# Top row inside build bar: pad status + Confirm / Cancel
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	_build_status_lbl = Label.new()
	_build_status_lbl.text = "Tap an empty glowing build pad to place a facility."
	_build_status_lbl.add_theme_font_size_override("font_size", 12)
	_build_status_lbl.add_theme_color_override("font_color", ThemeFactory.TEXT_PRIMARY)
	_build_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(_build_status_lbl)

	_build_confirm_btn = Button.new()
	_build_confirm_btn.text = "CONFIRM BUILD"
	_build_confirm_btn.custom_minimum_size = Vector2(120, 34)
	ThemeFactory.style_button(_build_confirm_btn, "green", 12)
	_build_confirm_btn.pressed.connect(_on_confirm_build)
	hdr.add_child(_build_confirm_btn)

	var cancel_btn := Button.new()
	cancel_btn.text = "CANCEL"
	cancel_btn.custom_minimum_size = Vector2(72, 34)
	ThemeFactory.style_button(cancel_btn, "red", 11)
	cancel_btn.pressed.connect(func(): GameState.cancel_build_mode())
	hdr.add_child(cancel_btn)
	vb.add_child(hdr)

	# Cards row for all 5 buildable facilities
	var cards := HBoxContainer.new()
	cards.add_theme_constant_override("separation", 6)
	vb.add_child(cards)

	for type_id in BuildingCatalog.BUILD_MENU_ORDER:
		var def := BuildingCatalog.get_def(type_id)
		var cost: Dictionary = def["cost"]
		var btn := Button.new()
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.custom_minimum_size = Vector2(90, 60)
		btn.text = "%s\n%d CR | %d MIN" % [str(def["name"]), int(cost["credits"]), int(cost["minerals"])]
		ThemeFactory.style_button(btn, "default", 11)
		var tid := type_id
		btn.pressed.connect(func(): GameState.enter_build_mode(tid, GameState.build_preview_pad_id))
		cards.add_child(btn)
		_build_card_buttons[type_id] = btn


func _build_toast_banner(root: Control) -> void:
	_toast_panel = PanelContainer.new()
	_toast_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toast_panel.offset_left = -200
	_toast_panel.offset_right = 200
	_toast_panel.offset_top = 66
	_toast_panel.offset_bottom = 106
	_toast_panel.visible = false
	_toast_panel.add_theme_stylebox_override("panel", ThemeFactory.make_panel_style(ThemeFactory.BG_PANEL, ThemeFactory.BORDER_AMBER, 4, 1, 6))
	root.add_child(_toast_panel)

	_toast_label = Label.new()
	_toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_toast_label.add_theme_font_size_override("font_size", 12)
	_toast_label.add_theme_color_override("font_color", ThemeFactory.TEXT_PRIMARY)
	_toast_panel.add_child(_toast_label)


func _build_modal_overlay(root: Control) -> void:
	_modal_backdrop = ColorRect.new()
	_modal_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_backdrop.color = Color(0.01, 0.02, 0.04, 0.76)
	_modal_backdrop.visible = false
	root.add_child(_modal_backdrop)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_backdrop.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(480, 340)
	card.add_theme_stylebox_override("panel", ThemeFactory.make_panel_style(ThemeFactory.BG_OBSIDIAN, ThemeFactory.BORDER_CYAN, 6, 1, 12))
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	card.add_child(vb)

	var hdr := HBoxContainer.new()
	_modal_title = Label.new()
	_modal_title.add_theme_font_size_override("font_size", 16)
	_modal_title.add_theme_color_override("font_color", ThemeFactory.TEXT_CYAN)
	_modal_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(_modal_title)

	var close_b := Button.new()
	close_b.text = "CLOSE"
	close_b.custom_minimum_size = Vector2(76, 32)
	ThemeFactory.style_button(close_b, "default", 11)
	close_b.pressed.connect(func(): _modal_backdrop.visible = false)
	hdr.add_child(close_b)
	vb.add_child(hdr)

	var div := ColorRect.new()
	div.custom_minimum_size = Vector2(0, 1)
	div.color = ThemeFactory.BORDER_STEEL
	vb.add_child(div)

	_modal_body = VBoxContainer.new()
	_modal_body.add_theme_constant_override("separation", 8)
	_modal_body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(_modal_body)


func _refresh_all() -> void:
	var s := GameState.sim
	(_res_labels["credits"] as Label).text = _fmt_num(s.credits)
	_set_rate_label("credits", float(s.rates["credits"]))

	var p_lbl := _res_labels["power"] as Label
	p_lbl.text = "%+d MW" % int(round(s.power_net))
	p_lbl.add_theme_color_override("font_color", ThemeFactory.TEXT_CYAN if s.power_net >= 0.0 else ThemeFactory.TEXT_RED)
	(_rate_labels["power"] as Label).text = "%d / %d" % [int(round(s.power_produced)), int(round(s.power_consumed))]

	(_res_labels["water"] as Label).text = _fmt_num(s.water)
	_set_rate_label("water", float(s.rates["water"]))

	(_res_labels["food"] as Label).text = _fmt_num(s.food)
	_set_rate_label("food", float(s.rates["food"]))

	(_res_labels["minerals"] as Label).text = _fmt_num(s.minerals)
	_set_rate_label("minerals", float(s.rates["minerals"]))

	(_res_labels["population"] as Label).text = "%d / %d" % [int(s.population), s.housing_capacity]
	(_rate_labels["population"] as Label).text = "Morale %d%%" % int(round(s.morale))

	var hr := int(floor(s.hour))
	var mn := int(floor((s.hour - float(hr)) * 60.0))
	_clock_label.text = "DAY %02d  %02d:%02d" % [s.day, hr, mn]

	for i in range(_speed_buttons.size()):
		ThemeFactory.style_button(_speed_buttons[i], "cyan" if s.sim_speed == i else "default", 12)

	# Objective card
	var obj := s.get_objective_status()
	_obj_surplus_lbl.text = "%s Resource Surplus" % ("[OK]" if bool(obj["surplus_ok"]) else "[  ]")
	_obj_surplus_lbl.add_theme_color_override("font_color", ThemeFactory.TEXT_GREEN if bool(obj["surplus_ok"]) else ThemeFactory.TEXT_PRIMARY)

	_obj_pop_lbl.text = "%s Population %d / %d" % [("[OK]" if bool(obj["pop_ok"]) else "[  ]"), int(obj["pop_current"]), int(obj["pop_target"])]
	_obj_pop_lbl.add_theme_color_override("font_color", ThemeFactory.TEXT_GREEN if bool(obj["pop_ok"]) else ThemeFactory.TEXT_PRIMARY)

	_obj_cmd_lbl.text = "%s Command Lv %d / %d" % [("[OK]" if bool(obj["cmd_ok"]) else "[  ]"), int(obj["cmd_level"]), int(obj["cmd_target"])]
	_obj_cmd_lbl.add_theme_color_override("font_color", ThemeFactory.TEXT_GREEN if bool(obj["cmd_ok"]) else ThemeFactory.TEXT_PRIMARY)

	if bool(obj["completed"]):
		_obj_status_badge.text = "STABILIZED"
		_obj_status_badge.add_theme_color_override("font_color", ThemeFactory.TEXT_CYAN)
	elif s.power_net < 0.0:
		_obj_status_badge.text = "LOW POWER"
		_obj_status_badge.add_theme_color_override("font_color", ThemeFactory.TEXT_RED)
	else:
		_obj_status_badge.text = "ONLINE"
		_obj_status_badge.add_theme_color_override("font_color", ThemeFactory.TEXT_GREEN)

	if _inspector_panel.visible and not GameState.selected_pad_id.is_empty():
		_refresh_inspector(GameState.selected_pad_id)
	if _build_bar.visible:
		_refresh_build_bar()


func _set_rate_label(key: String, rate_val: float) -> void:
	var lbl := _rate_labels[key] as Label
	lbl.text = "%+d/m" % int(round(rate_val))
	if rate_val > 0.1:
		lbl.add_theme_color_override("font_color", ThemeFactory.TEXT_GREEN)
	elif rate_val < -0.1:
		lbl.add_theme_color_override("font_color", ThemeFactory.TEXT_RED)
	else:
		lbl.add_theme_color_override("font_color", ThemeFactory.TEXT_MUTED)


func _on_selection_changed(pad_id: String) -> void:
	if pad_id.is_empty() or not GameState.sim.buildings.has(pad_id):
		_inspector_panel.visible = false
		_objective_panel.visible = not GameState.build_mode_active
		return
	_inspector_panel.visible = true
	_objective_panel.visible = false
	_refresh_inspector(pad_id)


func _refresh_inspector(pad_id: String) -> void:
	if not GameState.sim.buildings.has(pad_id):
		_inspector_panel.visible = false
		_objective_panel.visible = not GameState.build_mode_active
		return
	var b: BuildingInstance = GameState.sim.buildings[pad_id]
	var def := b.get_def()
	var mult := BuildingCatalog.get_level_multiplier(b.level)

	_insp_title.text = b.get_display_name().to_upper()
	_insp_sub.text = "%s  |  LV %d / %d" % [str(def["category"]).to_upper(), b.level, int(def["max_level"])]
	_insp_status.text = b.get_state_label()
	_insp_status.add_theme_color_override(
		"font_color",
		ThemeFactory.TEXT_GREEN if b.state == BuildingInstance.State.OPERATIONAL else (ThemeFactory.TEXT_AMBER if b.state == BuildingInstance.State.UNDER_CONSTRUCTION else ThemeFactory.TEXT_RED)
	)
	_insp_desc.text = str(def["description"])

	var lines: PackedStringArray = []
	var p_out: float = float(def["power_output"]) * mult
	var p_dem: float = float(def["power_demand"]) * (1.0 + 0.35 * float(b.level - 1))
	if p_out > 0.0:
		lines.append("Power Output: +%d MW" % int(round(p_out)))
	if p_dem > 0.0:
		lines.append("Power Demand: -%d MW" % int(round(p_dem)))
	var prod: Dictionary = def["production"]
	for k in ["credits", "minerals", "water", "food"]:
		var v: float = float(prod.get(k, 0.0)) * mult * b.efficiency
		if v > 0.1:
			lines.append("%s Output: +%d / min" % [k.capitalize(), int(round(v))])
	var housing: int = int(round(float(def["housing"]) * mult))
	if housing > 0:
		lines.append("Housing Capacity: +%d Citizens" % housing)
	lines.append("Efficiency: %d%%" % int(round(b.efficiency * 100.0)))
	_insp_stats.text = "\n".join(lines)

	var upg := GameState.sim.can_upgrade_building(pad_id)
	if b.can_upgrade():
		var cost := BuildingCatalog.get_upgrade_cost(b.type_id, b.level)
		_insp_upgrade_btn.text = "UPGRADE TO LV %d  (%d CR | %d MIN)" % [b.level + 1, int(cost["credits"]), int(cost["minerals"])]
		_insp_upgrade_btn.disabled = not bool(upg["ok"])
	else:
		_insp_upgrade_btn.text = "MAX LEVEL REACHED" if b.state != BuildingInstance.State.UNDER_CONSTRUCTION else "CONSTRUCTING..."
		_insp_upgrade_btn.disabled = true

	_insp_remove_btn.visible = bool(def.get("removable", true))


func _on_build_mode_changed(active: bool, _type_id: String, _target_pad_id: String) -> void:
	_build_bar.visible = active
	_objective_panel.visible = not active and GameState.selected_pad_id.is_empty()
	ThemeFactory.style_button(_nav_build_btn, "amber" if active else "cyan", 12)
	if active:
		_refresh_build_bar()


func _refresh_build_bar() -> void:
	for tid in _build_card_buttons:
		var btn: Button = _build_card_buttons[tid]
		ThemeFactory.style_button(btn, "cyan" if tid == GameState.build_type_id else "default", 11)

	if GameState.build_preview_pad_id.is_empty():
		_build_status_lbl.text = "All pads occupied or tap an empty glowing pad."
		_build_status_lbl.add_theme_color_override("font_color", ThemeFactory.TEXT_AMBER)
		_build_confirm_btn.disabled = true
		return

	var pad := SectorData.get_pad(GameState.build_preview_pad_id)
	var def := BuildingCatalog.get_def(GameState.build_type_id)
	var check := GameState.sim.can_place_building(GameState.build_preview_pad_id, GameState.build_type_id)
	if bool(check["ok"]):
		_build_status_lbl.text = "READY: %s on %s" % [str(def["name"]), str(pad.get("label", GameState.build_preview_pad_id))]
		_build_status_lbl.add_theme_color_override("font_color", ThemeFactory.TEXT_GREEN)
		_build_confirm_btn.disabled = false
	else:
		_build_status_lbl.text = "CANNOT BUILD: %s" % str(check["reason"])
		_build_status_lbl.add_theme_color_override("font_color", ThemeFactory.TEXT_RED)
		_build_confirm_btn.disabled = true


func _on_toggle_build_bar() -> void:
	if GameState.build_mode_active:
		GameState.cancel_build_mode()
	else:
		GameState.enter_build_mode(BuildingCatalog.BUILD_MENU_ORDER[0])


func _on_confirm_build() -> void:
	var res := GameState.confirm_build()
	if not bool(res.get("ok", false)):
		_show_toast(str(res.get("reason", "Cannot construct")))


func _on_upgrade_pressed() -> void:
	if GameState.selected_pad_id.is_empty():
		return
	var res := GameState.sim.upgrade_building(GameState.selected_pad_id)
	if bool(res.get("ok", false)):
		SaveManager.save_game(GameState.sim, SaveManager.AUTOSAVE_SLOT)
	else:
		_show_toast(str(res.get("reason", "Cannot upgrade")))


func _on_remove_pressed() -> void:
	if GameState.selected_pad_id.is_empty():
		return
	if GameState.sim.remove_building(GameState.selected_pad_id):
		GameState.select_pad("")
		SaveManager.save_game(GameState.sim, SaveManager.AUTOSAVE_SLOT)
		_show_toast("Facility decommissioned. 50% resources recovered.")


func _on_alert(title: String, message: String, _severity: String) -> void:
	_show_toast("%s — %s" % [title.to_upper(), message])


func _show_toast(msg: String) -> void:
	_toast_label.text = msg
	_toast_panel.visible = true
	_toast_timer = 3.4


func _clear_modal() -> void:
	for c in _modal_body.get_children():
		c.queue_free()


func _open_manage_modal() -> void:
	_clear_modal()
	_modal_title.text = "SECTOR 01 — ECONOMY & WORKFORCE"
	var s := GameState.sim
	var info := Label.new()
	info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	info.add_theme_font_size_override("font_size", 13)
	info.add_theme_color_override("font_color", ThemeFactory.TEXT_PRIMARY)
	info.text = (
		"Active Facilities: %d / %d Build Pads\n"
		+ "Power Grid: %d MW Produced / %d MW Consumed (Efficiency: %d%%)\n"
		+ "Water Network: %d stored (%+d/min)\n"
		+ "Food Supply: %d stored (%+d/min)\n"
		+ "Population: %d / %d Housing Capacity | Morale: %d%%\n\n"
		+ "Tip: Tap any empty glowing pad on the deck or press BUILD to expand Sector 01."
	) % [
		s.buildings.size(),
		SectorData.PADS.size(),
		int(round(s.power_produced)),
		int(round(s.power_consumed)),
		int(round(s.grid_efficiency * 100.0)),
		int(s.water),
		int(round(float(s.rates["water"]))),
		int(s.food),
		int(round(float(s.rates["food"]))),
		int(s.population),
		s.housing_capacity,
		int(round(s.morale)),
	]
	_modal_body.add_child(info)
	_modal_backdrop.visible = true


func _open_sectors_modal() -> void:
	_clear_modal()
	_modal_title.text = "SUBTERRANEAN SECTOR MAP"
	var sectors := [
		["SECTOR 01 — THE FOUNDRY", "ONLINE  |  Active Outpost", ThemeFactory.TEXT_GREEN],
		["SECTOR 02 — THE RESERVOIR", "LOCKED  |  Phase 3 Expansion (Aquifer Caverns)", ThemeFactory.TEXT_MUTED],
		["SECTOR 03 — THE DEEPWORKS", "LOCKED  |  Phase 3 Expansion (Heavy Minerals)", ThemeFactory.TEXT_MUTED],
		["SECTOR 04 — THE NEON DISTRICT", "LOCKED  |  Commerce & High-Density Civic", ThemeFactory.TEXT_MUTED],
		["SECTOR 05 — THE ARCHIVE", "LOCKED  |  Lost Research Infrastructure", ThemeFactory.TEXT_MUTED],
		["SECTOR 06 — THE BLACK REACH", "LOCKED  |  Hostile Frontier & Deep Core", ThemeFactory.TEXT_RED],
	]
	for item in sectors:
		var row := PanelContainer.new()
		row.add_theme_stylebox_override("panel", ThemeFactory.make_panel_style(ThemeFactory.BG_CARD, ThemeFactory.BORDER_STEEL, 4, 1, 8))
		var hb := HBoxContainer.new()
		var n := Label.new()
		n.text = str(item[0])
		n.add_theme_font_size_override("font_size", 12)
		n.add_theme_color_override("font_color", ThemeFactory.TEXT_PRIMARY)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var st := Label.new()
		st.text = str(item[1])
		st.add_theme_font_size_override("font_size", 11)
		st.add_theme_color_override("font_color", item[2] as Color)
		hb.add_child(n)
		hb.add_child(st)
		row.add_child(hb)
		_modal_body.add_child(row)
	_modal_backdrop.visible = true


func _open_settings_modal() -> void:
	_clear_modal()
	_modal_title.text = "SYSTEM — GRAPHICS, HUD ZOOM & SAVES"

	# HUD Scale / Zoom Selector
	var z_lbl := Label.new()
	z_lbl.text = "HUD ZOOM SCALE (TOUCH MAGNIFICATION)"
	z_lbl.add_theme_font_size_override("font_size", 11)
	z_lbl.add_theme_color_override("font_color", ThemeFactory.TEXT_AMBER)
	_modal_body.add_child(z_lbl)

	var z_row := HBoxContainer.new()
	z_row.add_theme_constant_override("separation", 6)
	var zoom_opts := [
		["100% (DEF)", 1.0],
		["110%", 1.10],
		["120%", 1.20],
		["130%", 1.30]
	]
	for z_opt in zoom_opts:
		var zb := Button.new()
		zb.text = str(z_opt[0])
		zb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		zb.custom_minimum_size = Vector2(0, 36)
		var z_val: float = float(z_opt[1])
		var is_sel := absf(_hud_scale_factor - z_val) < 0.05
		ThemeFactory.style_button(zb, "cyan" if is_sel else "default", 12)
		zb.pressed.connect(func():
			_apply_hud_zoom(z_val)
			_open_settings_modal()
		)
		z_row.add_child(zb)
	_modal_body.add_child(z_row)

	# Graphics Quality Profile
	var q_lbl := Label.new()
	q_lbl.text = "VISUAL QUALITY PROFILE"
	q_lbl.add_theme_font_size_override("font_size", 11)
	q_lbl.add_theme_color_override("font_color", ThemeFactory.TEXT_AMBER)
	_modal_body.add_child(q_lbl)

	var q_row := HBoxContainer.new()
	q_row.add_theme_constant_override("separation", 6)
	for prof in [GameState.QUALITY_LOW, GameState.QUALITY_MEDIUM, GameState.QUALITY_HIGH]:
		var qb := Button.new()
		qb.text = prof
		qb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		qb.custom_minimum_size = Vector2(0, 36)
		ThemeFactory.style_button(qb, "cyan" if GameState.quality_profile == prof else "default", 12)
		var p_val: String = prof
		qb.pressed.connect(func():
			GameState.set_quality_profile(p_val)
			_open_settings_modal()
		)
		q_row.add_child(qb)
	_modal_body.add_child(q_row)

	# Manual Save / Load Slots
	var s_lbl := Label.new()
	s_lbl.text = "LOCAL SAVE SLOTS (AUTOSAVE ACTIVE)"
	s_lbl.add_theme_font_size_override("font_size", 11)
	s_lbl.add_theme_color_override("font_color", ThemeFactory.TEXT_AMBER)
	_modal_body.add_child(s_lbl)

	for slot_i in range(1, 4):
		var slot_id := "slot_%d" % slot_i
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		var sum := Label.new()
		sum.text = "Slot %d: %s" % [slot_i, SaveManager.get_slot_summary(slot_id)]
		sum.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sum.add_theme_font_size_override("font_size", 11)
		sum.add_theme_color_override("font_color", ThemeFactory.TEXT_PRIMARY)
		row.add_child(sum)

		var save_b := Button.new()
		save_b.text = "SAVE"
		save_b.custom_minimum_size = Vector2(68, 30)
		ThemeFactory.style_button(save_b, "cyan", 11)
		save_b.pressed.connect(func():
			SaveManager.save_game(GameState.sim, slot_id)
			_show_toast("Saved to Slot %d." % slot_i)
			_open_settings_modal()
		)
		row.add_child(save_b)

		var load_b := Button.new()
		load_b.text = "LOAD"
		load_b.custom_minimum_size = Vector2(68, 30)
		load_b.disabled = not SaveManager.has_save(slot_id)
		ThemeFactory.style_button(load_b, "green", 11)
		load_b.pressed.connect(func():
			if GameState.load_slot(slot_id):
				_modal_backdrop.visible = false
				_show_toast("Loaded Slot %d." % slot_i)
		)
		row.add_child(load_b)
		_modal_body.add_child(row)

	var reset_b := Button.new()
	reset_b.text = "NEW CAMPAIGN (RESET SECTOR 01)"
	reset_b.custom_minimum_size = Vector2(0, 34)
	ThemeFactory.style_button(reset_b, "red", 11)
	reset_b.pressed.connect(func():
		GameState.start_new_campaign()
		_modal_backdrop.visible = false
		_show_toast("New Campaign initialized in Sector 01 — The Foundry.")
	)
	_modal_body.add_child(reset_b)

	_modal_backdrop.visible = true


func _fmt_num(v: float) -> String:
	if v >= 10000.0:
		return "%.1fK" % (v / 1000.0)
	return str(int(round(v)))
