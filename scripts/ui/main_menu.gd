extends Control
## Main Menu with live 3D showcase of the player's equipped vehicle and full navigation.

var _stage: VehiclePreviewStage

func _ready() -> void:
	_build_ui()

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
	_stage.auto_rotate_speed = 0.32
	_stage.camera_distance = 6.4
	_stage.camera_height = 2.0
	vp.add_child(_stage)
	_stage.show_vehicle(GameManager.selected_vehicle_id)

	var grad_left := ColorRect.new()
	grad_left.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	grad_left.offset_right = 460
	grad_left.color = Color(0.02, 0.03, 0.075, 0.72)
	grad_left.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(grad_left)

	# Top Header Bar
	var top_bar := HBoxContainer.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_left = 32
	top_bar.offset_top = 22
	top_bar.offset_right = -32
	top_bar.offset_bottom = 96
	add_child(top_bar)

	var brand_box := VBoxContainer.new()
	brand_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(brand_box)

	var title := Label.new()
	title.text = "VYROX RACING"
	title.add_theme_color_override("font_color", VyroxUITheme.NEON_BLUE)
	title.add_theme_font_size_override("font_size", 42)
	brand_box.add_child(title)

	var tag := Label.new()
	tag.text = "BEYOND THE LIMITS."
	tag.add_theme_color_override("font_color", VyroxUITheme.NEON_PURPLE)
	tag.add_theme_font_size_override("font_size", 15)
	brand_box.add_child(tag)

	var info_panel := PanelContainer.new()
	info_panel.add_theme_stylebox_override("panel", VyroxUITheme.make_panel_style(VyroxUITheme.NEON_PURPLE))
	top_bar.add_child(info_panel)

	var info_hbox := HBoxContainer.new()
	info_hbox.add_theme_constant_override("separation", 20)
	info_panel.add_child(info_hbox)

	var vdata := VehicleCatalog.get_vehicle_by_id(GameManager.selected_vehicle_id)
	var active_lbl := Label.new()
	active_lbl.text = "RIDE: %s" % vdata.display_name
	active_lbl.add_theme_color_override("font_color", Color(0.9, 0.95, 1.0))
	active_lbl.add_theme_font_size_override("font_size", 17)
	info_hbox.add_child(active_lbl)

	var credits_lbl := Label.new()
	credits_lbl.text = "%d CR" % SaveManager.get_credits()
	credits_lbl.add_theme_color_override("font_color", VyroxUITheme.NEON_ORANGE)
	credits_lbl.add_theme_font_size_override("font_size", 20)
	info_hbox.add_child(credits_lbl)

	# Left Menu Stack
	var nav := VBoxContainer.new()
	nav.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	nav.offset_left = 36
	nav.offset_top = -170
	nav.offset_right = 380
	nav.offset_bottom = 260
	nav.add_theme_constant_override("separation", 14)
	add_child(nav)

	_add_nav_btn(nav, "QUICK RACE", VyroxUITheme.NEON_BLUE, func():
		GameManager.change_scene("res://scenes/ui/track_select.tscn")
	)
	_add_nav_btn(nav, "CAREER MODE", VyroxUITheme.NEON_ORANGE, func():
		GameManager.change_scene("res://scenes/ui/career_screen.tscn")
	)
	_add_nav_btn(nav, "3D GARAGE", VyroxUITheme.NEON_PURPLE, func():
		GameManager.change_scene("res://scenes/ui/garage_screen.tscn")
	)
	_add_nav_btn(nav, "PROVING GROUND", VyroxUITheme.NEON_BLUE, func():
		GameManager.change_scene("res://scenes/tracks/proving_ground_m2.tscn")
	)
	_add_nav_btn(nav, "ONLINE & LEADERBOARDS", Color(0.45, 0.58, 0.8), func():
		GameManager.change_scene("res://scenes/ui/online_hub.tscn")
	)
	_add_nav_btn(nav, "SETTINGS", Color(0.65, 0.72, 0.88), func():
		GameManager.change_scene("res://scenes/ui/settings_screen.tscn")
	)

func _add_nav_btn(parent: Control, label: String, accent: Color, callback: Callable) -> void:
	var btn := Button.new()
	btn.text = label
	btn.custom_minimum_size = Vector2(320, 56)
	btn.add_theme_font_size_override("font_size", 20)
	VyroxUITheme.style_button(btn, accent)
	btn.pressed.connect(callback)
	parent.add_child(btn)
