extends Control
## Race / Track Selection screen for Quick Race (8 racers).

var _tracks: Array[TrackData] = []
var _selected_idx: int = 0
var _selected_laps: int = 3

var _title_lbl: Label
var _loc_lbl: Label
var _desc_lbl: Label
var _stats_lbl: Label
var _best_lbl: Label
var _laps_lbl: Label

func _ready() -> void:
	_tracks = TrackCatalog.get_all_tracks()
	for i in _tracks.size():
		if _tracks[i].id == GameManager.selected_track_id:
			_selected_idx = i
			break
	_build_ui()
	_refresh_track()

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = VyroxUITheme.BG_DARK
	add_child(bg)

	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 28
	top.offset_top = 20
	top.offset_right = -28
	top.offset_bottom = 78
	add_child(top)

	var back_btn := Button.new()
	back_btn.text = "◀ MENU"
	back_btn.custom_minimum_size = Vector2(130, 48)
	VyroxUITheme.style_button(back_btn, VyroxUITheme.NEON_PURPLE)
	back_btn.pressed.connect(func(): GameManager.change_scene("res://scenes/ui/main_menu.tscn"))
	top.add_child(back_btn)

	var header := Label.new()
	header.text = "QUICK RACE — SELECT CIRCUIT"
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_theme_color_override("font_color", VyroxUITheme.NEON_BLUE)
	header.add_theme_font_size_override("font_size", 30)
	top.add_child(header)

	var body := HBoxContainer.new()
	body.set_anchors_preset(Control.PRESET_FULL_RECT)
	body.offset_left = 36
	body.offset_top = 104
	body.offset_right = -36
	body.offset_bottom = -36
	body.add_theme_constant_override("separation", 24)
	add_child(body)

	# Track Cards Column
	var left_col := VBoxContainer.new()
	left_col.custom_minimum_size = Vector2(380, 0)
	left_col.add_theme_constant_override("separation", 14)
	body.add_child(left_col)

	for i in _tracks.size():
		var t := _tracks[i]
		var btn := Button.new()
		btn.text = "%s\n%s • %dm" % [t.display_name.to_upper(), t.location, t.track_length_meters]
		btn.custom_minimum_size = Vector2(360, 86)
		btn.add_theme_font_size_override("font_size", 18)
		VyroxUITheme.style_button(btn, VyroxUITheme.NEON_BLUE if i == 0 else VyroxUITheme.NEON_ORANGE)
		var idx := i
		btn.pressed.connect(func():
			_selected_idx = idx
			_refresh_track()
		)
		left_col.add_child(btn)

	# Track Detail Panel
	var detail_panel := PanelContainer.new()
	detail_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_panel.add_theme_stylebox_override("panel", VyroxUITheme.make_panel_style(VyroxUITheme.NEON_PURPLE))
	body.add_child(detail_panel)

	var dv := VBoxContainer.new()
	dv.add_theme_constant_override("separation", 14)
	detail_panel.add_child(dv)

	_loc_lbl = Label.new()
	_loc_lbl.add_theme_color_override("font_color", VyroxUITheme.NEON_ORANGE)
	_loc_lbl.add_theme_font_size_override("font_size", 16)
	dv.add_child(_loc_lbl)

	_title_lbl = Label.new()
	_title_lbl.add_theme_color_override("font_color", Color.WHITE)
	_title_lbl.add_theme_font_size_override("font_size", 34)
	dv.add_child(_title_lbl)

	_desc_lbl = Label.new()
	_desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc_lbl.add_theme_color_override("font_color", Color(0.84, 0.90, 0.98))
	_desc_lbl.add_theme_font_size_override("font_size", 17)
	dv.add_child(_desc_lbl)

	_stats_lbl = Label.new()
	_stats_lbl.add_theme_color_override("font_color", VyroxUITheme.NEON_BLUE)
	_stats_lbl.add_theme_font_size_override("font_size", 17)
	dv.add_child(_stats_lbl)

	_best_lbl = Label.new()
	_best_lbl.add_theme_color_override("font_color", Color(0.35, 0.96, 0.65))
	_best_lbl.add_theme_font_size_override("font_size", 16)
	dv.add_child(_best_lbl)

	var lap_row := HBoxContainer.new()
	lap_row.add_theme_constant_override("separation", 12)
	dv.add_child(lap_row)

	_laps_lbl = Label.new()
	_laps_lbl.text = "LAPS: 3"
	_laps_lbl.custom_minimum_size = Vector2(110, 0)
	_laps_lbl.add_theme_color_override("font_color", Color.WHITE)
	_laps_lbl.add_theme_font_size_override("font_size", 18)
	lap_row.add_child(_laps_lbl)

	for laps in [1, 3, 5]:
		var lb := Button.new()
		lb.text = "%d LAPS" % laps
		lb.custom_minimum_size = Vector2(105, 42)
		VyroxUITheme.style_button(lb, VyroxUITheme.NEON_PURPLE)
		var l_val: int = int(laps)
		lb.pressed.connect(func():
			_selected_laps = l_val
			_laps_lbl.text = "LAPS: %d" % _selected_laps
		)
		lap_row.add_child(lb)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dv.add_child(spacer)

	var start_btn := Button.new()
	start_btn.text = "START 8-RACER GRAND PRIX ▶"
	start_btn.custom_minimum_size = Vector2(0, 62)
	start_btn.add_theme_font_size_override("font_size", 22)
	VyroxUITheme.style_button(start_btn, VyroxUITheme.NEON_BLUE, Color(0.0, 0.36, 0.58, 0.95))
	start_btn.pressed.connect(_on_start_race)
	dv.add_child(start_btn)

func _refresh_track() -> void:
	if _tracks.is_empty():
		return
	var t := _tracks[_selected_idx]
	_loc_lbl.text = t.location.to_upper()
	_title_lbl.text = t.display_name
	_desc_lbl.text = t.description
	_stats_lbl.text = "LENGTH: %dm/LAP  •  1ST PRIZE: %d CR  •  8 RACERS" % [t.track_length_meters, t.reward_credits_1st]
	var best := SaveManager.get_best_time(t.id)
	if best > 0.0:
		var mins := int(best) / 60
		var rem := fmod(best, 60.0)
		_best_lbl.text = "BEST RACE TIME: %02d:%05.2f" % [mins, rem]
	else:
		_best_lbl.text = "BEST RACE TIME: --:--.--"

func _on_start_race() -> void:
	if _tracks.is_empty():
		return
	var t := _tracks[_selected_idx]
	GameManager.start_quick_race(t.id, _selected_laps)
