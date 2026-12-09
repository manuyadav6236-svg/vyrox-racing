extends Control
## Audio, Graphics Quality, Performance HUD, and Save Data settings.

var _confirm_reset: bool = false
var _reset_btn: Button
var _quality_lbl: Label

func _ready() -> void:
	_build_ui()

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
	header.text = "SETTINGS"
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_theme_color_override("font_color", VyroxUITheme.NEON_BLUE)
	header.add_theme_font_size_override("font_size", 30)
	top.add_child(header)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 120
	panel.offset_top = 104
	panel.offset_right = -120
	panel.offset_bottom = -36
	panel.add_theme_stylebox_override("panel", VyroxUITheme.make_panel_style(VyroxUITheme.NEON_BLUE))
	add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 16)
	panel.add_child(vbox)

	var s: Dictionary = SaveManager.data.get("settings", {})
	_add_slider(vbox, "MASTER VOLUME", float(s.get("master_volume", 0.85)), func(val: float):
		SaveManager.data["settings"]["master_volume"] = val
		AudioManager.master_volume = val
		AudioManager.apply_volumes()
		SaveManager.save_game()
	)
	_add_slider(vbox, "MUSIC VOLUME", float(s.get("music_volume", 0.70)), func(val: float):
		SaveManager.data["settings"]["music_volume"] = val
		AudioManager.music_volume = val
		AudioManager.apply_volumes()
		SaveManager.save_game()
	)
	_add_slider(vbox, "SFX VOLUME", float(s.get("sfx_volume", 0.90)), func(val: float):
		SaveManager.data["settings"]["sfx_volume"] = val
		AudioManager.sfx_volume = val
		AudioManager.apply_volumes()
		SaveManager.save_game()
	)

	# Graphics Quality Row
	var q_row := HBoxContainer.new()
	q_row.add_theme_constant_override("separation", 12)
	vbox.add_child(q_row)

	var q_title := Label.new()
	q_title.text = "GRAPHICS QUALITY"
	q_title.custom_minimum_size = Vector2(220, 0)
	q_title.add_theme_font_size_override("font_size", 18)
	q_row.add_child(q_title)

	var q_names := ["LOW (BATTERY)", "MEDIUM (BALANCED)", "HIGH (SHARP)"]
	var current_q := int(s.get("graphics_quality", 1))
	_quality_lbl = Label.new()
	_quality_lbl.text = q_names[clampi(current_q, 0, 2)]
	_quality_lbl.custom_minimum_size = Vector2(210, 0)
	_quality_lbl.add_theme_color_override("font_color", VyroxUITheme.NEON_BLUE)
	_quality_lbl.add_theme_font_size_override("font_size", 16)
	q_row.add_child(_quality_lbl)

	for i in 3:
		var qb := Button.new()
		qb.text = ["LOW", "MED", "HIGH"][i]
		qb.custom_minimum_size = Vector2(96, 42)
		VyroxUITheme.style_button(qb, VyroxUITheme.NEON_PURPLE)
		var q_idx := i
		qb.pressed.connect(func():
			SaveManager.data["settings"]["graphics_quality"] = q_idx
			SaveManager.save_game()
			GameManager.apply_graphics_quality(q_idx)
			_quality_lbl.text = q_names[q_idx]
		)
		q_row.add_child(qb)

	# Show FPS Toggle
	var fps_row := HBoxContainer.new()
	fps_row.add_theme_constant_override("separation", 16)
	vbox.add_child(fps_row)

	var fps_lbl := Label.new()
	fps_lbl.text = "SHOW FPS COUNTER IN RACE"
	fps_lbl.custom_minimum_size = Vector2(260, 0)
	fps_lbl.add_theme_font_size_override("font_size", 18)
	fps_row.add_child(fps_lbl)

	var fps_chk := CheckButton.new()
	fps_chk.button_pressed = bool(s.get("show_fps", false))
	fps_chk.text = "ENABLED" if fps_chk.button_pressed else "DISABLED"
	fps_chk.toggled.connect(func(on: bool):
		fps_chk.text = "ENABLED" if on else "DISABLED"
		SaveManager.data["settings"]["show_fps"] = on
		SaveManager.save_game()
	)
	fps_row.add_child(fps_chk)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vbox.add_child(spacer)

	_reset_btn = Button.new()
	_reset_btn.text = "RESET CAREER & GARAGE PROGRESS"
	_reset_btn.custom_minimum_size = Vector2(0, 48)
	VyroxUITheme.style_button(_reset_btn, VyroxUITheme.NEON_ORANGE, Color(0.28, 0.08, 0.12, 0.9))
	_reset_btn.pressed.connect(_on_reset_pressed)
	vbox.add_child(_reset_btn)

func _add_slider(parent: Control, label_text: String, initial: float, on_change: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	parent.add_child(row)

	var lbl := Label.new()
	lbl.text = label_text
	lbl.custom_minimum_size = Vector2(220, 0)
	lbl.add_theme_font_size_override("font_size", 18)
	row.add_child(lbl)

	var slider := HSlider.new()
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = initial
	row.add_child(slider)

	var val_lbl := Label.new()
	val_lbl.custom_minimum_size = Vector2(64, 0)
	val_lbl.text = "%d%%" % int(round(initial * 100.0))
	val_lbl.add_theme_color_override("font_color", VyroxUITheme.NEON_BLUE)
	val_lbl.add_theme_font_size_override("font_size", 16)
	row.add_child(val_lbl)

	slider.value_changed.connect(func(v: float):
		val_lbl.text = "%d%%" % int(round(v * 100.0))
		on_change.call(v)
	)

func _on_reset_pressed() -> void:
	if not _confirm_reset:
		_confirm_reset = true
		_reset_btn.text = "TAP AGAIN TO CONFIRM FULL PROGRESS RESET"
		return
	SaveManager.reset_progress()
	GameManager.set_selected_vehicle("vyrox_gt")
	GameManager.set_selected_track("neon_apex")
	_confirm_reset = false
	_reset_btn.text = "PROGRESS RESET COMPLETE"
