extends Control
## Future Online Architecture hub (Multiplayer, Friends, Matchmaking, Leaderboards).
## Explicitly displays offline prototype status via OnlineServiceInterface without faking online play.

var _status_label: Label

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
	header.text = "ONLINE & LEADERBOARDS"
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_theme_color_override("font_color", VyroxUITheme.NEON_BLUE)
	header.add_theme_font_size_override("font_size", 30)
	top.add_child(header)

	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_FULL_RECT)
	panel.offset_left = 140
	panel.offset_top = 112
	panel.offset_right = -140
	panel.offset_bottom = -48
	panel.add_theme_stylebox_override("panel", VyroxUITheme.make_panel_style(VyroxUITheme.NEON_PURPLE))
	add_child(panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 18)
	panel.add_child(vbox)

	var notice := Label.new()
	notice.text = GameManager.online_service.get_status_message()
	notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	notice.add_theme_color_override("font_color", VyroxUITheme.NEON_ORANGE)
	notice.add_theme_font_size_override("font_size", 20)
	vbox.add_child(notice)

	var arch := Label.new()
	arch.text = "Prepared Service Boundaries:\n• Online Matchmaking (8-Player Lobby)\n• Friends Invitation System\n• Global Circuit Leaderboards\n• Cloud Progression Sync\n\nAll single-player Career, Quick Race (8 Racers), and 3D Garage features are 100% playable offline."
	arch.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	arch.add_theme_color_override("font_color", Color(0.86, 0.90, 0.98))
	arch.add_theme_font_size_override("font_size", 17)
	vbox.add_child(arch)

	_status_label = Label.new()
	_status_label.text = ""
	_status_label.add_theme_color_override("font_color", VyroxUITheme.NEON_BLUE)
	_status_label.add_theme_font_size_override("font_size", 15)
	vbox.add_child(_status_label)

	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 14)
	vbox.add_child(btn_row)

	var mm_btn := Button.new()
	mm_btn.text = "CHECK MATCHMAKING"
	mm_btn.custom_minimum_size = Vector2(220, 48)
	VyroxUITheme.style_button(mm_btn, VyroxUITheme.NEON_BLUE)
	mm_btn.pressed.connect(func():
		var res := GameManager.online_service.request_matchmaking(GameManager.selected_track_id, GameManager.selected_vehicle_id)
		_status_label.text = String(res.get("message", "Offline"))
	)
	btn_row.add_child(mm_btn)

	var lb_btn := Button.new()
	lb_btn.text = "FETCH LEADERBOARDS"
	lb_btn.custom_minimum_size = Vector2(220, 48)
	VyroxUITheme.style_button(lb_btn, VyroxUITheme.NEON_PURPLE)
	lb_btn.pressed.connect(func():
		var rows := GameManager.online_service.fetch_leaderboard(GameManager.selected_track_id)
		_status_label.text = "Leaderboards offline (%d remote entries). Local best times are shown in Track Select." % rows.size()
	)
	btn_row.add_child(lb_btn)
