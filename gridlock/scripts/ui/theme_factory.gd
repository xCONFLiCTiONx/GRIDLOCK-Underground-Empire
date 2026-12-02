class_name ThemeFactory
extends RefCounted

## GRIDLOCK 2.0 — Obsidian, Warm Orange & Crimson Command-Center Design System.
## Zero blue-tinted legacy UI. Crisp high-contrast dark surfaces.

const BG_OBSIDIAN := Color(0.071, 0.071, 0.078, 0.94)  # #121214
const BG_PANEL    := Color(0.082, 0.082, 0.094, 0.94)  # #151518
const BG_CARD     := Color(0.102, 0.102, 0.118, 0.96)  # #1A1A1E
const BG_RAISED   := Color(0.133, 0.133, 0.153, 0.98)  # #222227
const BORDER_DARK := Color(0.173, 0.173, 0.200, 0.95)  # #2C2C33
const BORDER_ORANGE  := Color(0.953, 0.502, 0.125, 0.96) # #F38020
const BORDER_CRIMSON := Color(0.937, 0.267, 0.267, 0.96) # #EF4444
const BORDER_GREEN   := Color(0.133, 0.773, 0.369, 0.96) # #22C55E
const BORDER_VIOLET  := Color(0.753, 0.518, 0.988, 0.96) # #C084FC
const BORDER_CYAN    := Color(0.133, 0.827, 0.933, 0.96) # #22D3EE

const TEXT_PRIMARY := Color(0.957, 0.957, 0.961, 1.0) # #F4F4F5
const TEXT_MUTED   := Color(0.631, 0.631, 0.667, 1.0) # #A1A1AA
const TEXT_ORANGE  := Color(0.980, 0.678, 0.247, 1.0) # #FAAD3F
const TEXT_GOLD    := Color(0.961, 0.702, 0.259, 1.0)
const TEXT_CRIMSON := Color(0.976, 0.360, 0.360, 1.0)
const TEXT_GREEN   := Color(0.200, 0.880, 0.480, 1.0)
const TEXT_VIOLET  := Color(0.780, 0.560, 1.000, 1.0)
const TEXT_CYAN    := Color(0.200, 0.860, 0.980, 1.0)


static func make_panel_style(bg: Color = BG_PANEL, border: Color = BORDER_DARK, radius: int = 8, border_w: int = 1, pad: int = 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(border_w)
	s.set_corner_radius_all(radius)
	s.content_margin_left = pad
	s.content_margin_right = pad
	s.content_margin_top = pad
	s.content_margin_bottom = pad
	return s


static func style_button(btn: Button, accent: String = "default", font_size: int = 13) -> void:
	var bg := BG_RAISED
	var bg_h := Color(0.18, 0.18, 0.21, 0.98)
	var bg_p := Color(0.10, 0.10, 0.12, 1.0)
	var brd := BORDER_DARK
	var txt := TEXT_PRIMARY

	match accent:
		"orange":
			bg = Color(0.169, 0.106, 0.055, 0.96)
			bg_h = Color(0.250, 0.150, 0.070, 0.98)
			bg_p = Color(0.120, 0.075, 0.035, 1.0)
			brd = BORDER_ORANGE
			txt = TEXT_ORANGE
		"orange_solid":
			bg = BORDER_ORANGE
			bg_h = TEXT_ORANGE
			bg_p = Color(0.78, 0.38, 0.08, 1.0)
			brd = TEXT_ORANGE
			txt = Color(0.07, 0.07, 0.08, 1.0)
		"crimson":
			bg = Color(0.200, 0.078, 0.090, 0.96)
			bg_h = Color(0.300, 0.105, 0.120, 0.98)
			bg_p = Color(0.150, 0.055, 0.065, 1.0)
			brd = BORDER_CRIMSON
			txt = Color(1.0, 0.86, 0.86, 1.0)
		"green":
			bg = Color(0.055, 0.161, 0.094, 0.96)
			bg_h = Color(0.085, 0.245, 0.140, 0.98)
			bg_p = Color(0.035, 0.115, 0.065, 1.0)
			brd = BORDER_GREEN
			txt = Color(0.84, 1.0, 0.90, 1.0)
		"violet":
			bg = Color(0.155, 0.085, 0.240, 0.96)
			bg_h = Color(0.220, 0.120, 0.340, 0.98)
			bg_p = Color(0.110, 0.060, 0.175, 1.0)
			brd = BORDER_VIOLET
			txt = Color(0.94, 0.86, 1.0, 1.0)
		"cyan":
			bg = Color(0.045, 0.160, 0.210, 0.96)
			bg_h = Color(0.070, 0.230, 0.300, 0.98)
			bg_p = Color(0.030, 0.115, 0.150, 1.0)
			brd = BORDER_CYAN
			txt = Color(0.84, 0.98, 1.0, 1.0)

	btn.add_theme_stylebox_override("normal", make_panel_style(bg, brd, 7, 1, 8))
	btn.add_theme_stylebox_override("hover", make_panel_style(bg_h, brd, 7, 1, 8))
	btn.add_theme_stylebox_override("pressed", make_panel_style(bg_p, BORDER_ORANGE, 7, 1, 8))
	btn.add_theme_stylebox_override("disabled", make_panel_style(Color(0.08, 0.08, 0.095, 0.65), Color(0.14, 0.14, 0.17, 0.5), 7, 1, 8))
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

	btn.add_theme_color_override("font_color", txt)
	btn.add_theme_color_override("font_hover_color", Color.WHITE if accent != "orange_solid" else Color.BLACK)
	btn.add_theme_color_override("font_pressed_color", TEXT_ORANGE)
	btn.add_theme_color_override("font_disabled_color", Color(0.45, 0.45, 0.50, 0.7))
	btn.add_theme_font_size_override("font_size", font_size)
	btn.focus_mode = Control.FOCUS_NONE
