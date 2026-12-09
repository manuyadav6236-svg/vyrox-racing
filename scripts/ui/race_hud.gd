class_name RaceHUD
extends CanvasLayer
## Displays vehicle telemetry, race position (1st-8th), lap counter, countdown,
## pause menu, and Android multi-touch controls.

signal reset_requested
signal camera_switch_requested
signal exit_requested
signal restart_requested

@onready var speed_label: Label = $Root/TopBar/TelemetryPanel/HBox/SpeedLabel
@onready var gear_label: Label = $Root/TopBar/TelemetryPanel/HBox/GearLabel
@onready var race_panel: PanelContainer = $Root/TopBar/RacePanel
@onready var pos_label: Label = $Root/TopBar/RacePanel/HBox/PosLabel
@onready var lap_label: Label = $Root/TopBar/RacePanel/HBox/LapLabel
@onready var timer_label: Label = $Root/TopBar/RacePanel/HBox/TimerLabel
@onready var drift_badge: Label = $Root/TopBar/DriftBadge
@onready var nitro_bar: ProgressBar = $Root/TopBar/NitroContainer/NitroBar
@onready var fps_label: Label = $Root/TopBar/FpsLabel
@onready var camera_btn: Button = $Root/TopBar/ActionButtons/CamButton
@onready var reset_btn: Button = $Root/TopBar/ActionButtons/ResetButton
@onready var menu_btn: Button = $Root/TopBar/ActionButtons/MenuButton
@onready var countdown_label: Label = $Root/CountdownLabel
@onready var pause_panel: ColorRect = $Root/PauseOverlay
@onready var resume_btn: Button = $Root/PauseOverlay/Center/Panel/VBox/ResumeButton
@onready var pause_restart_btn: Button = $Root/PauseOverlay/Center/Panel/VBox/RestartButton
@onready var pause_menu_btn: Button = $Root/PauseOverlay/Center/Panel/VBox/MenuButton

var target_vehicle: VehicleController
var race_mode_enabled: bool = false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	camera_btn.pressed.connect(func(): camera_switch_requested.emit())
	reset_btn.pressed.connect(func(): reset_requested.emit())
	menu_btn.pressed.connect(_on_pause_pressed)
	resume_btn.pressed.connect(_on_resume_pressed)
	pause_restart_btn.pressed.connect(_on_pause_restart)
	pause_menu_btn.pressed.connect(_on_pause_menu)

	drift_badge.visible = false
	countdown_label.visible = false
	pause_panel.visible = false
	race_panel.visible = race_mode_enabled

	if SaveManager and SaveManager.data.has("settings"):
		fps_label.visible = bool(SaveManager.data["settings"].get("show_fps", false))
	else:
		fps_label.visible = false

func set_race_mode(enabled: bool) -> void:
	race_mode_enabled = enabled
	if race_panel != null:
		race_panel.visible = enabled

func bind_vehicle(vehicle: VehicleController) -> void:
	target_vehicle = vehicle
	if target_vehicle != null and not target_vehicle.telemetry_updated.is_connected(_on_telemetry_updated):
		target_vehicle.telemetry_updated.connect(_on_telemetry_updated)

func update_race_info(rank: int, total_racers: int, lap: int, total_laps: int, elapsed_sec: float) -> void:
	if not race_mode_enabled:
		set_race_mode(true)
	pos_label.text = "%s / %d" % [_ordinal(rank), total_racers]
	lap_label.text = "LAP %d/%d" % [mini(lap, total_laps), total_laps]
	var mins := int(elapsed_sec) / 60
	var rem := fmod(elapsed_sec, 60.0)
	timer_label.text = "%02d:%05.2f" % [mins, rem]

func show_countdown_text(text_str: String, accent: Color = Color(0.0, 0.898, 1.0, 1.0)) -> void:
	countdown_label.text = text_str
	countdown_label.add_theme_color_override("font_color", accent)
	countdown_label.visible = not text_str.is_empty()

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		if pause_panel.visible:
			_on_resume_pressed()
		else:
			_on_pause_pressed()

func _on_pause_pressed() -> void:
	if not race_mode_enabled:
		exit_requested.emit()
		return
	get_tree().paused = true
	pause_panel.visible = true

func _on_resume_pressed() -> void:
	pause_panel.visible = false
	get_tree().paused = false

func _on_pause_restart() -> void:
	pause_panel.visible = false
	get_tree().paused = false
	restart_requested.emit()

func _on_pause_menu() -> void:
	pause_panel.visible = false
	get_tree().paused = false
	exit_requested.emit()

func _process(_delta: float) -> void:
	if fps_label.visible:
		fps_label.text = "%d FPS" % Engine.get_frames_per_second()

func _on_telemetry_updated(speed_kmh: float, nitro_ratio: float, is_drifting: bool, gear: int) -> void:
	speed_label.text = "%03d KM/H" % int(round(speed_kmh))
	gear_label.text = "G%d" % gear
	nitro_bar.value = nitro_ratio * 100.0
	drift_badge.visible = is_drifting

func _ordinal(n: int) -> String:
	match n:
		1: return "1ST"
		2: return "2ND"
		3: return "3RD"
		_: return "%dTH" % n
