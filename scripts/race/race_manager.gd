class_name RaceManager
extends Node3D
## Coordinates an 8-racer (1 player + 7 AI) 3-lap circuit race:
## grid spawning, 3-2-1-GO countdown, sector-validated lap tracking,
## live 1st-8th rankings, finish results, and restart/menu flow.

enum RaceState {
	COUNTDOWN,
	RACING,
	FINISHED,
}

const AI_PROFILES: Array[Dictionary] = [
	{"name": "K. VANCE", "skill": 1.01, "lane": -4.5, "primary": Color(0.55, 0.12, 0.85), "accent": Color(0.0, 0.92, 1.0)},
	{"name": "S. NAKAMURA", "skill": 0.98, "lane": 4.2, "primary": Color(0.92, 0.22, 0.14), "accent": Color(1.0, 0.55, 0.15)},
	{"name": "R. CROSS", "skill": 0.96, "lane": -2.0, "primary": Color(0.10, 0.65, 0.45), "accent": Color(0.30, 1.0, 0.65)},
	{"name": "M. VEGA", "skill": 0.94, "lane": 2.4, "primary": Color(0.88, 0.58, 0.08), "accent": Color(1.0, 0.85, 0.25)},
	{"name": "A. VOLKOV", "skill": 0.91, "lane": -5.8, "primary": Color(0.18, 0.22, 0.34), "accent": Color(0.62, 0.42, 1.0)},
	{"name": "L. CHEN", "skill": 0.89, "lane": 5.5, "primary": Color(0.78, 0.14, 0.52), "accent": Color(1.0, 0.35, 0.78)},
	{"name": "D. KAISER", "skill": 0.86, "lane": 0.0, "primary": Color(0.14, 0.42, 0.68), "accent": Color(0.0, 0.9, 1.0)},
]

@export var vehicle_scene: PackedScene = preload("res://scenes/vehicles/vyrox_gt.tscn")
@export var track_data: TrackData
@export var total_laps: int = 3

@onready var circuit_builder: CircuitBuilder = $CircuitBuilder
@onready var race_path: Path3D = $RacePath
@onready var chase_camera: ChaseCamera = $ChaseCamera
@onready var race_hud: RaceHUD = $RaceHUD
@onready var results_overlay: RaceResultsOverlay = $RaceResultsOverlay
@onready var race_sfx: RaceSFX = $RaceSFX
@onready var racers_container: Node3D = $Racers

var _state: RaceState = RaceState.COUNTDOWN
var _countdown_timer: float = 3.6
var _last_countdown_step: int = 4
var _go_banner_timer: float = 0.0
var _race_elapsed: float = 0.0
var _track_length: float = 1000.0

var _racers: Array[Dictionary] = []
var _all_vehicles: Array[VehicleController] = []
var _player_entry: Dictionary = {}

func _ready() -> void:
	if GameManager and GameManager.race_laps > 0:
		total_laps = GameManager.race_laps
	elif track_data != null:
		total_laps = track_data.default_laps

	if circuit_builder != null:
		circuit_builder.build_circuit()

	if race_path != null and race_path.curve != null:
		_track_length = maxf(race_path.curve.get_baked_length(), 10.0)

	_spawn_racers()
	_wire_hud()
	_start_countdown()

func _spawn_racers() -> void:
	var grid := circuit_builder.get_grid_transforms(8)
	if grid.size() < 8:
		push_error("RaceManager: Grid transforms count < 8.")
		return

	# Place player in P8 (slot index 7) for exciting overtaking pack racing
	var player_slot_idx := 7
	var ai_idx := 0
	var all_vehicle_defs := VehicleCatalog.get_all_vehicles()
	var player_vdata := VehicleCatalog.get_vehicle_by_id(GameManager.selected_vehicle_id)
	var player_scene := load(player_vdata.scene_path) as PackedScene
	if player_scene == null:
		player_scene = vehicle_scene

	for slot_idx in 8:
		var is_human := (slot_idx == player_slot_idx)
		var spawn_scene := player_scene
		if not is_human and not all_vehicle_defs.is_empty():
			var ai_vdata := all_vehicle_defs[ai_idx % all_vehicle_defs.size()]
			var loaded := load(ai_vdata.scene_path) as PackedScene
			if loaded != null:
				spawn_scene = loaded

		var car := spawn_scene.instantiate() as VehicleController
		car.is_player = is_human

		if is_human:
			car.name = "PlayerCar"
			car.racer_name = "PLAYER"
		else:
			var prof: Dictionary = AI_PROFILES[ai_idx]
			car.name = "AIRacer_%d" % (ai_idx + 1)
			car.racer_name = String(prof["name"])

		racers_container.add_child(car)
		car.reset_to_transform(grid[slot_idx])
		car.set_controls_enabled(false)

		if not is_human:
			var prof: Dictionary = AI_PROFILES[ai_idx]
			car.apply_livery_colors(prof["primary"], prof["accent"])

		_all_vehicles.append(car)

		var entry := {
			"vehicle": car,
			"driver": null,
			"is_player": is_human,
			"name": car.racer_name,
			"lap": 1,
			"sector": -1,
			"finished": false,
			"finish_time": 0.0,
			"sort_score": -100.0 - float(slot_idx),
			"rank": slot_idx + 1,
		}

		if is_human:
			_player_entry = entry
		else:
			var prof: Dictionary = AI_PROFILES[ai_idx]
			var ai_driver := AIRacerDriver.new()
			car.set_input_driver(ai_driver)
			ai_driver.controls_enabled = false
			ai_driver.setup(car, race_path, _all_vehicles, float(prof["skill"]), float(prof["lane"]))
			entry["driver"] = ai_driver
			ai_idx += 1

		_racers.append(entry)

	# Ensure all AI drivers have full reference to all 8 spawned vehicles
	for entry in _racers:
		if not entry["is_player"] and entry["driver"] is AIRacerDriver:
			(entry["driver"] as AIRacerDriver).all_vehicles = _all_vehicles

func _wire_hud() -> void:
	var player_car: VehicleController = _player_entry.get("vehicle") as VehicleController
	if chase_camera != null and player_car != null:
		chase_camera.set_target(player_car)

	if race_hud != null:
		race_hud.set_race_mode(true)
		if player_car != null:
			race_hud.bind_vehicle(player_car)
		race_hud.update_race_info(8, 8, 1, total_laps, 0.0)
		race_hud.camera_switch_requested.connect(func(): if chase_camera: chase_camera.cycle_mode())
		race_hud.reset_requested.connect(_reset_player_to_track)
		race_hud.restart_requested.connect(_restart_race)
		race_hud.exit_requested.connect(_return_to_menu)

	if results_overlay != null:
		results_overlay.restart_requested.connect(_restart_race)
		results_overlay.menu_requested.connect(_return_to_menu)

func _start_countdown() -> void:
	_state = RaceState.COUNTDOWN
	_countdown_timer = 3.2
	_last_countdown_step = 4
	_race_elapsed = 0.0

func _physics_process(delta: float) -> void:
	match _state:
		RaceState.COUNTDOWN:
			_process_countdown(delta)
		RaceState.RACING:
			_process_racing(delta)
		RaceState.FINISHED:
			if _go_banner_timer > 0.0:
				_go_banner_timer -= delta
				if _go_banner_timer <= 0.0 and race_hud != null:
					race_hud.show_countdown_text("")

func _process_countdown(delta: float) -> void:
	_countdown_timer -= delta
	var step := int(ceil(_countdown_timer))
	if step != _last_countdown_step and step >= 1 and step <= 3:
		_last_countdown_step = step
		if race_hud != null:
			var col := Color(1.0, 0.42, 0.17) if step == 1 else Color(0.0, 0.898, 1.0)
			race_hud.show_countdown_text(str(step), col)
		if race_sfx != null:
			race_sfx.play_countdown_tick()

	if _countdown_timer <= 0.0:
		_state = RaceState.RACING
		_go_banner_timer = 1.1
		if race_hud != null:
			race_hud.show_countdown_text("GO!", Color(0.25, 1.0, 0.55))
		if race_sfx != null:
			race_sfx.play_go()
		for entry in _racers:
			var car: VehicleController = entry["vehicle"]
			car.set_controls_enabled(true)

func _process_racing(delta: float) -> void:
	_race_elapsed += delta

	if _go_banner_timer > 0.0:
		_go_banner_timer -= delta
		if _go_banner_timer <= 0.0 and race_hud != null:
			race_hud.show_countdown_text("")

	if race_path == null or race_path.curve == null:
		return

	var curve := race_path.curve
	for entry in _racers:
		if entry["finished"]:
			continue

		var car: VehicleController = entry["vehicle"]
		var local_pos := race_path.to_local(car.global_position)
		var offset := curve.get_closest_offset(local_pos)
		var q := _track_length * 0.25
		var sec: int = entry["sector"]
		var lap: int = entry["lap"]

		if sec == -1 and offset < q:
			sec = 0
		elif sec == 0 and offset >= q and offset < q * 2.0:
			sec = 1
		elif sec == 1 and offset >= q * 2.0 and offset < q * 3.0:
			sec = 2
		elif sec == 2 and offset >= q * 3.0:
			sec = 3
		elif sec == 3 and offset < q:
			lap += 1
			if lap > total_laps:
				entry["finished"] = true
				entry["finish_time"] = _race_elapsed
				entry["sort_score"] = 1_000_000.0 - _race_elapsed
				if not entry["is_player"] and entry["driver"] is AIRacerDriver:
					(entry["driver"] as AIRacerDriver).race_finished = true
				elif entry["is_player"]:
					_on_player_finished()
			else:
				sec = 0
				if entry["is_player"]:
					_on_player_lap_completed(lap)

		entry["sector"] = sec
		entry["lap"] = lap

		if not entry["finished"]:
			var lap_prog := offset
			if sec == -1:
				lap_prog = offset - _track_length
			elif sec == 0 and offset > q * 3.0:
				lap_prog = offset - _track_length
			entry["sort_score"] = float(lap - 1) * _track_length + lap_prog

	# Sort racers descending by sort_score to assign live 1st..8th ranks
	var sorted: Array = _racers.duplicate()
	sorted.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["sort_score"] > b["sort_score"])
	for i in sorted.size():
		sorted[i]["rank"] = i + 1

	# Competitive AI pace balancing relative to player
	var player_score := float(_player_entry.get("sort_score", 0.0))
	for entry in _racers:
		if not entry["is_player"] and entry["driver"] is AIRacerDriver:
			var gap := player_score - float(entry["sort_score"])
			var mod := 1.0
			if gap > 90.0:
				mod = 1.05
			elif gap < -120.0:
				mod = 0.94
			(entry["driver"] as AIRacerDriver).set_pace_modifier(mod)

	if race_hud != null:
		race_hud.update_race_info(
			int(_player_entry.get("rank", 8)),
			_racers.size(),
			int(_player_entry.get("lap", 1)),
			total_laps,
			_race_elapsed
		)

func _on_player_lap_completed(new_lap: int) -> void:
	if race_sfx != null:
		race_sfx.play_lap_complete()
	if race_hud != null:
		var msg := "FINAL LAP!" if new_lap == total_laps else "LAP %d / %d" % [new_lap, total_laps]
		var col := Color(1.0, 0.42, 0.17) if new_lap == total_laps else Color(0.55, 0.36, 0.96)
		race_hud.show_countdown_text(msg, col)
		_go_banner_timer = 1.6

func _on_player_finished() -> void:
	_state = RaceState.FINISHED
	if race_sfx != null:
		race_sfx.play_finish()

	var player_car := _player_entry.get("vehicle") as VehicleController
	if player_car != null:
		player_car.set_controls_enabled(false)

	var standings: Array = _racers.duplicate()
	standings.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["sort_score"] > b["sort_score"])

	var player_rank := 8
	var formatted: Array[Dictionary] = []
	for i in standings.size():
		var s: Dictionary = standings[i]
		var r := i + 1
		if s["is_player"]:
			player_rank = r
		formatted.append({
			"rank": r,
			"name": s["name"],
			"is_player": s["is_player"],
			"finished": s["finished"],
			"time": s["finish_time"],
		})

	var credits := _calculate_reward(player_rank)
	var player_time := float(_player_entry.get("finish_time", 0.0))

	if GameManager and GameManager.is_career_event:
		if player_rank <= GameManager.active_career_required_rank:
			credits += GameManager.active_career_bonus_credits
			if SaveManager and not GameManager.active_career_event_id.is_empty():
				SaveManager.mark_career_event_completed(GameManager.active_career_event_id)

	if SaveManager:
		SaveManager.add_credits(credits)
		if track_data != null and player_time > 0.0:
			SaveManager.record_best_time(track_data.id, player_time)

	if results_overlay != null:
		results_overlay.show_results(formatted, player_rank, credits)

func _calculate_reward(rank: int) -> int:
	if track_data != null:
		match rank:
			1: return track_data.reward_credits_1st
			2: return track_data.reward_credits_2nd
			3: return track_data.reward_credits_3rd
	match rank:
		1: return 5000
		2: return 3000
		3: return 1500
		_: return 800

func _reset_player_to_track() -> void:
	var car := _player_entry.get("vehicle") as VehicleController
	if car == null or race_path == null or race_path.curve == null:
		return
	var curve := race_path.curve
	var off := curve.get_closest_offset(race_path.to_local(car.global_position))
	var p0 := race_path.to_global(curve.sample_baked(off, true))
	var p1 := race_path.to_global(curve.sample_baked(fposmod(off + 2.5, _track_length), true))
	var fwd := p1 - p0
	fwd.y = 0.0
	fwd = fwd.normalized() if fwd.length_squared() > 0.001 else Vector3.FORWARD
	var target := Transform3D(Basis.looking_at(-fwd, Vector3.UP), p0 + Vector3.UP * 0.4)
	car.reset_to_transform(target)

func _restart_race() -> void:
	get_tree().paused = false
	get_tree().reload_current_scene()

func _return_to_menu() -> void:
	get_tree().paused = false
	GameManager.change_scene("res://scenes/ui/main_menu.tscn")
