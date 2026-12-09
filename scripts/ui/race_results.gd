class_name RaceResultsOverlay
extends CanvasLayer
## Displays final 8-racer standings, race time, rewards, and Restart / Menu actions.

signal restart_requested
signal menu_requested

@onready var title_label: Label = $Backdrop/Center/Panel/VBox/TitleLabel
@onready var subtitle_label: Label = $Backdrop/Center/Panel/VBox/SubtitleLabel
@onready var standings_list: VBoxContainer = $Backdrop/Center/Panel/VBox/StandingsBox
@onready var reward_label: Label = $Backdrop/Center/Panel/VBox/RewardLabel
@onready var restart_btn: Button = $Backdrop/Center/Panel/VBox/Buttons/RestartButton
@onready var menu_btn: Button = $Backdrop/Center/Panel/VBox/Buttons/MenuButton

func _ready() -> void:
	visible = false
	restart_btn.pressed.connect(func(): restart_requested.emit())
	menu_btn.pressed.connect(func(): menu_requested.emit())

func show_results(standings: Array[Dictionary], player_rank: int, credits_earned: int) -> void:
	visible = true
	title_label.text = _ordinal(player_rank) + " PLACE"
	subtitle_label.text = "RACE COMPLETE — VYROX GRAND PRIX"
	reward_label.text = "+%d CREDITS EARNED" % credits_earned

	for child in standings_list.get_children():
		child.queue_free()

	for entry in standings:
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		var is_player := bool(entry.get("is_player", false))
		var col := Color(0.0, 0.92, 1.0, 1.0) if is_player else Color(0.86, 0.90, 0.98, 0.9)

		var rank_lbl := Label.new()
		rank_lbl.custom_minimum_size = Vector2(54, 0)
		rank_lbl.text = _ordinal(int(entry.get("rank", 1)))
		rank_lbl.add_theme_color_override("font_color", col)
		rank_lbl.add_theme_font_size_override("font_size", 18)
		row.add_child(rank_lbl)

		var name_lbl := Label.new()
		name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_lbl.text = String(entry.get("name", "RACER")) + ("  (YOU)" if is_player else "")
		name_lbl.add_theme_color_override("font_color", col)
		name_lbl.add_theme_font_size_override("font_size", 18)
		row.add_child(name_lbl)

		var time_lbl := Label.new()
		time_lbl.custom_minimum_size = Vector2(110, 0)
		time_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		time_lbl.text = _format_time(float(entry.get("time", 0.0)), bool(entry.get("finished", false)))
		time_lbl.add_theme_color_override("font_color", Color(1.0, 0.55, 0.25, 1.0) if is_player else Color(0.7, 0.78, 0.9, 0.85))
		time_lbl.add_theme_font_size_override("font_size", 17)
		row.add_child(time_lbl)

		standings_list.add_child(row)

func _ordinal(n: int) -> String:
	match n:
		1: return "1ST"
		2: return "2ND"
		3: return "3RD"
		_: return "%dTH" % n

func _format_time(sec: float, finished: bool) -> String:
	if not finished:
		return "RACING"
	var mins := int(sec) / 60
	var rem := fmod(sec, 60.0)
	return "%02d:%05.2f" % [mins, rem]
