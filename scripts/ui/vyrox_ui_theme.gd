class_name VyroxUITheme
extends RefCounted
## Shared dark-futuristic neon UI styling helpers (blue, purple, orange accents).

const BG_DARK := Color(0.027, 0.035, 0.075, 1.0)
const PANEL_BG := Color(0.04, 0.055, 0.115, 0.88)
const NEON_BLUE := Color(0.0, 0.898, 1.0, 1.0)
const NEON_PURPLE := Color(0.545, 0.361, 0.965, 1.0)
const NEON_ORANGE := Color(1.0, 0.420, 0.173, 1.0)

static func make_panel_style(border_color: Color = NEON_BLUE, radius: int = 12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = PANEL_BG
	s.border_color = Color(border_color.r, border_color.g, border_color.b, 0.78)
	s.set_border_width_all(2)
	s.set_corner_radius_all(radius)
	s.content_margin_left = 18.0
	s.content_margin_top = 14.0
	s.content_margin_right = 18.0
	s.content_margin_bottom = 14.0
	return s

static func style_button(btn: Button, accent: Color = NEON_BLUE, fill: Color = Color(0.06, 0.14, 0.28, 0.92)) -> void:
	var normal := StyleBoxFlat.new()
	normal.bg_color = fill
	normal.border_color = Color(accent.r, accent.g, accent.b, 0.85)
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(10)
	normal.content_margin_left = 18.0
	normal.content_margin_top = 10.0
	normal.content_margin_right = 18.0
	normal.content_margin_bottom = 10.0

	var hover := normal.duplicate() as StyleBoxFlat
	hover.bg_color = Color(accent.r * 0.28, accent.g * 0.28, accent.b * 0.34, 0.96)
	hover.border_color = accent

	var pressed := normal.duplicate() as StyleBoxFlat
	pressed.bg_color = Color(accent.r * 0.45, accent.g * 0.45, accent.b * 0.5, 1.0)
	pressed.border_color = NEON_ORANGE

	var disabled := normal.duplicate() as StyleBoxFlat
	disabled.bg_color = Color(0.05, 0.06, 0.10, 0.6)
	disabled.border_color = Color(0.25, 0.28, 0.38, 0.5)

	btn.add_theme_stylebox_override("normal", normal)
	btn.add_theme_stylebox_override("hover", hover)
	btn.add_theme_stylebox_override("pressed", pressed)
	btn.add_theme_stylebox_override("disabled", disabled)
	btn.add_theme_color_override("font_color", Color(0.95, 0.98, 1.0))
	btn.add_theme_color_override("font_hover_color", Color.WHITE)
	btn.add_theme_color_override("font_disabled_color", Color(0.5, 0.55, 0.65))
	btn.pressed.connect(func(): if AudioManager: AudioManager.play_ui_click())

static func style_progress_bar(bar: ProgressBar, fill_color: Color = NEON_BLUE) -> void:
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.03, 0.04, 0.09, 0.9)
	bg.border_color = Color(0.25, 0.3, 0.48, 0.6)
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(5)

	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	fill.set_corner_radius_all(5)

	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fill)
	bar.show_percentage = false
