extends Control
## Animated 3D cinematic intro transitioning smoothly into MainMenu.

var _transitioned: bool = false
var _title_box: VBoxContainer
var _stage: VehiclePreviewStage

func _ready() -> void:
	_build_ui()
	_play_intro_sequence()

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
	_stage.auto_rotate_speed = 0.72
	_stage.camera_distance = 5.4
	_stage.camera_height = 1.75
	vp.add_child(_stage)
	_stage.show_vehicle(GameManager.selected_vehicle_id)

	var veil := ColorRect.new()
	veil.set_anchors_preset(Control.PRESET_FULL_RECT)
	veil.color = Color(0.02, 0.03, 0.07, 0.45)
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(veil)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)

	_title_box = VBoxContainer.new()
	_title_box.add_theme_constant_override("separation", 10)
	_title_box.modulate.a = 0.0
	center.add_child(_title_box)

	var title := Label.new()
	title.text = "VYROX RACING"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_color_override("font_color", VyroxUITheme.NEON_BLUE)
	title.add_theme_font_size_override("font_size", 68)
	_title_box.add_child(title)

	var tag := Label.new()
	tag.text = "BEYOND THE LIMITS."
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tag.add_theme_color_override("font_color", VyroxUITheme.NEON_PURPLE)
	tag.add_theme_font_size_override("font_size", 24)
	_title_box.add_child(tag)

	var skip_btn := Button.new()
	skip_btn.text = "TAP TO CONTINUE ▶"
	skip_btn.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	skip_btn.offset_left = -260
	skip_btn.offset_top = -80
	skip_btn.offset_right = -28
	skip_btn.offset_bottom = -28
	VyroxUITheme.style_button(skip_btn, VyroxUITheme.NEON_ORANGE)
	skip_btn.pressed.connect(_go_to_menu)
	add_child(skip_btn)

func _play_intro_sequence() -> void:
	var tw := create_tween()
	tw.tween_property(_title_box, "modulate:a", 1.0, 0.9)
	tw.tween_interval(2.4)
	tw.tween_property(self, "modulate:a", 0.0, 0.45)
	tw.tween_callback(_go_to_menu)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch and event.pressed:
		_go_to_menu()
	elif event is InputEventKey and event.pressed:
		_go_to_menu()

func _go_to_menu() -> void:
	if _transitioned:
		return
	_transitioned = true
	GameManager.change_scene("res://scenes/ui/main_menu.tscn")
