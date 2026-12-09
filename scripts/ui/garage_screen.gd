extends Control
## Interactive 3D Garage: vehicle selection (Sports Car, Supercar, Racing Bike),
## credit unlocks, stat bars, and live livery customization.

const PRIMARY_PALETTE: Array[Color] = [
	Color(0.05, 0.25, 0.58),
	Color(0.38, 0.16, 0.72),
	Color(0.88, 0.18, 0.16),
	Color(0.08, 0.58, 0.42),
	Color(0.95, 0.42, 0.12),
	Color(0.12, 0.14, 0.20),
]

const ACCENT_PALETTE: Array[Color] = [
	Color(0.0, 0.90, 1.0),
	Color(0.55, 0.36, 0.96),
	Color(1.0, 0.42, 0.17),
	Color(0.25, 1.0, 0.55),
	Color(1.0, 0.85, 0.22),
	Color(1.0, 0.28, 0.68),
]

var _stage: VehiclePreviewStage
var _vehicles: Array[VehicleData] = []
var _current_index: int = 0
var _dragging: bool = false

var _credits_label: Label
var _name_label: Label
var _class_label: Label
var _top_speed_label: Label
var _bar_speed: ProgressBar
var _bar_accel: ProgressBar
var _bar_handling: ProgressBar
var _bar_nitro: ProgressBar
var _action_btn: Button
var _status_msg: Label
var _vehicle_buttons: Array[Button] = []

func _ready() -> void:
	_vehicles = VehicleCatalog.get_all_vehicles()
	for i in _vehicles.size():
		if _vehicles[i].id == GameManager.selected_vehicle_id:
			_current_index = i
			break
	_build_ui()
	_select_vehicle(_current_index)

func _build_ui() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.color = VyroxUITheme.BG_DARK
	add_child(bg)

	var vpc := SubViewportContainer.new()
	vpc.set_anchors_preset(Control.PRESET_FULL_RECT)
	vpc.stretch = true
	add_child(vpc)

	var vp := SubViewport.new()
	vp.size = Vector2i(1280, 720)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vpc.add_child(vp)

	_stage = VehiclePreviewStage.new()
	_stage.auto_rotate_speed = 0.22
	_stage.camera_distance = 5.8
	_stage.camera_height = 1.9
	vp.add_child(_stage)

	# Drag area for 3D turntable orbit
	var drag_zone := Control.new()
	drag_zone.set_anchors_preset(Control.PRESET_FULL_RECT)
	drag_zone.gui_input.connect(_on_stage_gui_input)
	add_child(drag_zone)

	# Top Bar
	var top := HBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 28
	top.offset_top = 18
	top.offset_right = -28
	top.offset_bottom = 78
	add_child(top)

	var back_btn := Button.new()
	back_btn.text = "◀ MENU"
	back_btn.custom_minimum_size = Vector2(130, 48)
	VyroxUITheme.style_button(back_btn, VyroxUITheme.NEON_PURPLE)
	back_btn.pressed.connect(func(): GameManager.change_scene("res://scenes/ui/main_menu.tscn"))
	top.add_child(back_btn)

	var title := Label.new()
	title.text = "3D GARAGE & CUSTOMIZATION"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", VyroxUITheme.NEON_BLUE)
	title.add_theme_font_size_override("font_size", 28)
	top.add_child(title)

	_credits_label = Label.new()
	_credits_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_credits_label.add_theme_color_override("font_color", VyroxUITheme.NEON_ORANGE)
	_credits_label.add_theme_font_size_override("font_size", 22)
	top.add_child(_credits_label)

	# Right Spec & Customization Panel
	var spec_panel := PanelContainer.new()
	spec_panel.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	spec_panel.offset_left = -410
	spec_panel.offset_top = -230
	spec_panel.offset_right = -24
	spec_panel.offset_bottom = 250
	spec_panel.add_theme_stylebox_override("panel", VyroxUITheme.make_panel_style(VyroxUITheme.NEON_BLUE))
	add_child(spec_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 10)
	spec_panel.add_child(vbox)

	_class_label = Label.new()
	_class_label.add_theme_color_override("font_color", VyroxUITheme.NEON_PURPLE)
	_class_label.add_theme_font_size_override("font_size", 14)
	vbox.add_child(_class_label)

	_name_label = Label.new()
	_name_label.add_theme_color_override("font_color", Color.WHITE)
	_name_label.add_theme_font_size_override("font_size", 26)
	vbox.add_child(_name_label)

	_top_speed_label = Label.new()
	_top_speed_label.add_theme_color_override("font_color", VyroxUITheme.NEON_BLUE)
	_top_speed_label.add_theme_font_size_override("font_size", 15)
	vbox.add_child(_top_speed_label)

	_bar_speed = _add_stat_row(vbox, "TOP SPEED", VyroxUITheme.NEON_BLUE)
	_bar_accel = _add_stat_row(vbox, "ACCELERATION", VyroxUITheme.NEON_PURPLE)
	_bar_handling = _add_stat_row(vbox, "HANDLING", Color(0.25, 0.95, 0.65))
	_bar_nitro = _add_stat_row(vbox, "NITRO", VyroxUITheme.NEON_ORANGE)

	var paint_lbl := Label.new()
	paint_lbl.text = "BODY PAINT"
	paint_lbl.add_theme_color_override("font_color", Color(0.8, 0.88, 1.0))
	paint_lbl.add_theme_font_size_override("font_size", 13)
	vbox.add_child(paint_lbl)
	_add_swatch_row(vbox, PRIMARY_PALETTE, true)

	var accent_lbl := Label.new()
	accent_lbl.text = "NEON ACCENT"
	accent_lbl.add_theme_color_override("font_color", Color(0.8, 0.88, 1.0))
	accent_lbl.add_theme_font_size_override("font_size", 13)
	vbox.add_child(accent_lbl)
	_add_swatch_row(vbox, ACCENT_PALETTE, false)

	_status_msg = Label.new()
	_status_msg.add_theme_color_override("font_color", VyroxUITheme.NEON_ORANGE)
	_status_msg.add_theme_font_size_override("font_size", 13)
	vbox.add_child(_status_msg)

	_action_btn = Button.new()
	_action_btn.custom_minimum_size = Vector2(0, 48)
	_action_btn.add_theme_font_size_override("font_size", 18)
	VyroxUITheme.style_button(_action_btn, VyroxUITheme.NEON_BLUE)
	_action_btn.pressed.connect(_on_action_pressed)
	vbox.add_child(_action_btn)

	# Bottom Vehicle Selector Strip
	var selector_bar := HBoxContainer.new()
	selector_bar.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	selector_bar.offset_left = 28
	selector_bar.offset_top = -94
	selector_bar.offset_right = 820
	selector_bar.offset_bottom = -22
	selector_bar.add_theme_constant_override("separation", 12)
	add_child(selector_bar)

	for i in _vehicles.size():
		var v := _vehicles[i]
		var btn := Button.new()
		btn.text = "%s\n(%s)" % [v.display_name, VehicleCatalog.get_class_label(v.vehicle_class)]
		btn.custom_minimum_size = Vector2(210, 64)
		btn.add_theme_font_size_override("font_size", 14)
		VyroxUITheme.style_button(btn, VyroxUITheme.NEON_PURPLE)
		var idx := i
		btn.pressed.connect(func(): _select_vehicle(idx))
		selector_bar.add_child(btn)
		_vehicle_buttons.append(btn)

func _add_stat_row(parent: Control, label_text: String, col: Color) -> ProgressBar:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	parent.add_child(row)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.custom_minimum_size = Vector2(118, 0)
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", Color(0.85, 0.9, 1.0))
	row.add_child(lbl)

	var bar := ProgressBar.new()
	bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bar.custom_minimum_size = Vector2(0, 14)
	bar.max_value = 100.0
	VyroxUITheme.style_progress_bar(bar, col)
	row.add_child(bar)
	return bar

func _add_swatch_row(parent: Control, colors: Array[Color], is_primary: bool) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	parent.add_child(row)

	for col in colors:
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(44, 30)
		var sb := StyleBoxFlat.new()
		sb.bg_color = col
		sb.border_color = Color.WHITE
		sb.set_border_width_all(1)
		sb.set_corner_radius_all(6)
		btn.add_theme_stylebox_override("normal", sb)
		btn.add_theme_stylebox_override("hover", sb)
		btn.add_theme_stylebox_override("pressed", sb)
		var picked := col
		btn.pressed.connect(func(): _apply_color_choice(picked, is_primary))
		row.add_child(btn)

func _on_stage_gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton:
		_dragging = event.pressed
	elif event is InputEventMouseMotion and _dragging:
		_stage.add_orbit_drag(event.relative.x)
	elif event is InputEventScreenDrag:
		_stage.add_orbit_drag(event.relative.x)

func _select_vehicle(index: int) -> void:
	if _vehicles.is_empty():
		return
	_current_index = clampi(index, 0, _vehicles.size() - 1)
	var v := _vehicles[_current_index]
	_stage.show_vehicle(v.id)
	_refresh_details()

func _apply_color_choice(color: Color, is_primary: bool) -> void:
	if _vehicles.is_empty():
		return
	var v := _vehicles[_current_index]
	if not SaveManager.is_vehicle_unlocked(v.id):
		_status_msg.text = "Unlock this vehicle first to save paint."
		return
	var cols := SaveManager.get_vehicle_colors(v.id, v.primary_color, v.accent_color)
	var p: Color = color if is_primary else cols["primary"]
	var a: Color = cols["accent"] if is_primary else color
	SaveManager.set_vehicle_colors(v.id, p, a)
	_stage.apply_preview_colors(p, a)
	_status_msg.text = "Livery updated!"

func _refresh_details() -> void:
	var v := _vehicles[_current_index]
	_credits_label.text = "%d CR" % SaveManager.get_credits()
	_class_label.text = VehicleCatalog.get_class_label(v.vehicle_class)
	_name_label.text = v.display_name
	_top_speed_label.text = "MAX SPEED: %d KM/H" % int(v.max_speed_kmh)

	_bar_speed.value = v.stat_speed * 100.0
	_bar_accel.value = v.stat_acceleration * 100.0
	_bar_handling.value = v.stat_handling * 100.0
	_bar_nitro.value = v.stat_nitro * 100.0

	var unlocked := v.unlocked_by_default or SaveManager.is_vehicle_unlocked(v.id)
	var equipped := (GameManager.selected_vehicle_id == v.id)

	_status_msg.text = ""
	if equipped:
		_action_btn.text = "EQUIPPED"
		_action_btn.disabled = true
	elif unlocked:
		_action_btn.text = "EQUIP VEHICLE"
		_action_btn.disabled = false
	else:
		_action_btn.text = "UNLOCK FOR %d CR" % v.unlock_cost
		_action_btn.disabled = SaveManager.get_credits() < v.unlock_cost
		if _action_btn.disabled:
			_status_msg.text = "Need %d more CR from races." % (v.unlock_cost - SaveManager.get_credits())

func _on_action_pressed() -> void:
	var v := _vehicles[_current_index]
	var unlocked := v.unlocked_by_default or SaveManager.is_vehicle_unlocked(v.id)
	if not unlocked:
		if SaveManager.unlock_vehicle(v.id, v.unlock_cost):
			GameManager.set_selected_vehicle(v.id)
			_status_msg.text = "Unlocked and equipped!"
		else:
			_status_msg.text = "Insufficient credits."
	else:
		GameManager.set_selected_vehicle(v.id)
		_status_msg.text = "Vehicle equipped!"
	_refresh_details()
