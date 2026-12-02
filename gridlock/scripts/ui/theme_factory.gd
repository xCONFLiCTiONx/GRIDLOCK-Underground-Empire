class_name ThemeFactory
extends RefCounted

## Programmatic GRIDLOCK Dark Tactical Command-Center Design System.
## Zero default engine UI styling.

const BG_OBSIDIAN := Color(0.043, 0.063, 0.098, 0.92)
const BG_PANEL := Color(0.068, 0.095, 0.145, 0.92)
const BG_CARD := Color(0.095, 0.130, 0.192, 0.95)
const BG_HOVER := Color(0.135, 0.185, 0.265, 0.96)
const BORDER_STEEL := Color(0.18, 0.25, 0.35, 0.92)
const BORDER_CYAN := Color(0.0, 0.85, 1.0, 0.92)
const BORDER_AMBER := Color(0.96, 0.62, 0.12, 0.92)
const BORDER_RED := Color(0.94, 0.26, 0.26, 0.92)
const BORDER_GREEN := Color(0.08, 0.85, 0.52, 0.92)

const TEXT_PRIMARY := Color(0.94, 0.96, 0.99, 1.0)
const TEXT_MUTED := Color(0.56, 0.64, 0.76, 1.0)
const TEXT_CYAN := Color(0.18, 0.88, 1.0, 1.0)
const TEXT_AMBER := Color(0.98, 0.70, 0.22, 1.0)
const TEXT_GREEN := Color(0.20, 0.90, 0.58, 1.0)
const TEXT_RED := Color(0.98, 0.35, 0.35, 1.0)


static func make_panel_style(bg: Color = BG_PANEL, border: Color = BORDER_STEEL, radius: int = 4, border_w: int = 1, pad: int = 10) -> StyleBoxFlat:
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


static func style_button(btn: Button, accent: String = "default", font_size: int = 14) -> void:
	var bg := BG_CARD
	var bg_h := BG_HOVER
	var bg_p := Color(0.05, 0.16, 0.24, 0.98)
	var brd := BORDER_STEEL
	var txt := TEXT_PRIMARY

	match accent:
		"cyan":
			bg = Color(0.03, 0.20, 0.28, 0.95)
			bg_h = Color(0.05, 0.28, 0.38, 0.98)
			bg_p = Color(0.02, 0.14, 0.20, 1.0)
			brd = BORDER_CYAN
			txt = Color(0.84, 0.98, 1.0, 1.0)
		"green":
			bg = Color(0.05, 0.22, 0.15, 0.95)
			bg_h = Color(0.08, 0.32, 0.22, 0.98)
			bg_p = Color(0.03, 0.16, 0.10, 1.0)
			brd = BORDER_GREEN
			txt = Color(0.84, 1.0, 0.92, 1.0)
		"red":
			bg = Color(0.24, 0.06, 0.08, 0.95)
			bg_h = Color(0.34, 0.09, 0.11, 0.98)
			bg_p = Color(0.18, 0.04, 0.06, 1.0)
			brd = BORDER_RED
			txt = Color(1.0, 0.86, 0.86, 1.0)
		"amber":
			bg = Color(0.24, 0.15, 0.04, 0.95)
			bg_h = Color(0.34, 0.22, 0.06, 0.98)
			bg_p = Color(0.18, 0.10, 0.02, 1.0)
			brd = BORDER_AMBER
			txt = Color(1.0, 0.94, 0.80, 1.0)

	btn.add_theme_stylebox_override("normal", make_panel_style(bg, brd, 4, 1, 8))
	btn.add_theme_stylebox_override("hover", make_panel_style(bg_h, brd, 4, 1, 8))
	btn.add_theme_stylebox_override("pressed", make_panel_style(bg_p, BORDER_CYAN, 4, 1, 8))
	btn.add_theme_stylebox_override("disabled", make_panel_style(Color(0.06, 0.08, 0.12, 0.65), Color(0.14, 0.18, 0.24, 0.5), 4, 1, 8))
	btn.add_theme_stylebox_override("focus", StyleBoxEmpty.new())

	btn.add_theme_color_override("font_color", txt)
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_pressed_color", TEXT_CYAN)
	btn.add_theme_color_override("font_disabled_color", Color(0.42, 0.48, 0.56, 0.7))
	btn.add_theme_font_size_override("font_size", font_size)
	btn.focus_mode = Control.FOCUS_NONE
