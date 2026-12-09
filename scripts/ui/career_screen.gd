extends Control
## Career Mode Championship ladder with unlock progression and bonus rewards.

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
	header.text = "CAREER CHAMPIONSHIP"
	header.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	header.add_theme_color_override("font_color", VyroxUITheme.NEON_ORANGE)
	header.add_theme_font_size_override("font_size", 30)
	top.add_child(header)

	var credits_lbl := Label.new()
	credits_lbl.text = "%d CR" % SaveManager.get_credits()
	credits_lbl.add_theme_color_override("font_color", VyroxUITheme.NEON_BLUE)
	credits_lbl.add_theme_font_size_override("font_size", 22)
	top.add_child(credits_lbl)

	var scroll := ScrollContainer.new()
	scroll.set_anchors_preset(Control.PRESET_FULL_RECT)
	scroll.offset_left = 48
	scroll.offset_top = 104
	scroll.offset_right = -48
	scroll.offset_bottom = -32
	add_child(scroll)

	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 16)
	scroll.add_child(list)

	var events := CareerCatalog.get_events()
	for ev in events:
		var ev_id := String(ev["id"])
		var unlock_after := String(ev["unlock_after"])
		var completed := SaveManager.is_career_event_completed(ev_id)
		var unlocked := unlock_after.is_empty() or SaveManager.is_career_event_completed(unlock_after)

		var border := Color(0.25, 0.95, 0.65) if completed else (VyroxUITheme.NEON_BLUE if unlocked else Color(0.3, 0.34, 0.45))
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", VyroxUITheme.make_panel_style(border))
		list.add_child(card)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 18)
		card.add_child(row)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.add_theme_constant_override("separation", 4)
		row.add_child(info)

		var tier_lbl := Label.new()
		var status_tag := "COMPLETED" if completed else ("UNLOCKED" if unlocked else "LOCKED")
		tier_lbl.text = "TIER %d  •  %s  •  BONUS +%d CR" % [int(ev["tier"]), status_tag, int(ev["bonus_credits"])]
		tier_lbl.add_theme_color_override("font_color", border)
		tier_lbl.add_theme_font_size_override("font_size", 14)
		info.add_child(tier_lbl)

		var title_lbl := Label.new()
		title_lbl.text = String(ev["title"])
		title_lbl.add_theme_color_override("font_color", Color.WHITE)
		title_lbl.add_theme_font_size_override("font_size", 24)
		info.add_child(title_lbl)

		var sub_lbl := Label.new()
		sub_lbl.text = String(ev["subtitle"])
		sub_lbl.add_theme_color_override("font_color", Color(0.8, 0.86, 0.96))
		sub_lbl.add_theme_font_size_override("font_size", 15)
		info.add_child(sub_lbl)

		var race_btn := Button.new()
		race_btn.custom_minimum_size = Vector2(180, 54)
		race_btn.text = "RACE AGAIN" if completed else ("RACE EVENT ▶" if unlocked else "LOCKED")
		race_btn.disabled = not unlocked
		VyroxUITheme.style_button(race_btn, VyroxUITheme.NEON_ORANGE if unlocked else Color(0.3, 0.35, 0.45))
		var ev_copy := ev.duplicate()
		race_btn.pressed.connect(func(): GameManager.start_career_event(ev_copy))
		row.add_child(race_btn)
