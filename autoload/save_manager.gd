extends Node
## Handles persistent player progression, unlocked vehicles, customizations,
## best times, settings, and career progress.

const SAVE_PATH := "user://vyrox_save.json"

var data: Dictionary = {
	"credits": 2500,
	"selected_vehicle_id": "vyrox_gt",
	"selected_track_id": "neon_apex",
	"unlocked_vehicles": ["vyrox_gt"],
	"vehicle_customizations": {},
	"career_completed_events": [],
	"best_lap_times": {},
	"settings": {
		"master_volume": 0.85,
		"music_volume": 0.70,
		"sfx_volume": 0.90,
		"graphics_quality": 1, # 0 = Low, 1 = Medium, 2 = High
		"control_scheme": 0,
		"show_fps": false,
	},
}

func _ready() -> void:
	load_game()

func load_game() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		save_game()
		return
	var file := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if file == null:
		return
	var parsed = JSON.parse_string(file.get_as_text())
	if typeof(parsed) == TYPE_DICTIONARY:
		_merge_dict(data, parsed)

func save_game() -> void:
	var file := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if file == null:
		push_warning("SaveManager: Could not open save file for writing.")
		return
	file.store_string(JSON.stringify(data, "\t"))

func reset_progress() -> void:
	data["credits"] = 2500
	data["selected_vehicle_id"] = "vyrox_gt"
	data["selected_track_id"] = "neon_apex"
	data["unlocked_vehicles"] = ["vyrox_gt"]
	data["vehicle_customizations"] = {}
	data["career_completed_events"] = []
	data["best_lap_times"] = {}
	save_game()

func get_credits() -> int:
	return int(data.get("credits", 0))

func add_credits(amount: int) -> void:
	data["credits"] = maxi(0, get_credits() + amount)
	save_game()

func is_vehicle_unlocked(vehicle_id: String) -> bool:
	var unlocked: Array = data.get("unlocked_vehicles", ["vyrox_gt"])
	return vehicle_id in unlocked

func unlock_vehicle(vehicle_id: String, cost: int) -> bool:
	if is_vehicle_unlocked(vehicle_id):
		return true
	if get_credits() < cost:
		return false
	data["credits"] = get_credits() - cost
	var unlocked: Array = data.get("unlocked_vehicles", ["vyrox_gt"])
	unlocked.append(vehicle_id)
	data["unlocked_vehicles"] = unlocked
	save_game()
	return true

func get_vehicle_colors(vehicle_id: String, default_primary: Color, default_accent: Color) -> Dictionary:
	var cust: Dictionary = data.get("vehicle_customizations", {})
	if cust.has(vehicle_id) and typeof(cust[vehicle_id]) == TYPE_DICTIONARY:
		var entry: Dictionary = cust[vehicle_id]
		return {
			"primary": Color.from_string(String(entry.get("primary", "")), default_primary),
			"accent": Color.from_string(String(entry.get("accent", "")), default_accent),
		}
	return {"primary": default_primary, "accent": default_accent}

func set_vehicle_colors(vehicle_id: String, primary: Color, accent: Color) -> void:
	if not data.has("vehicle_customizations") or typeof(data["vehicle_customizations"]) != TYPE_DICTIONARY:
		data["vehicle_customizations"] = {}
	data["vehicle_customizations"][vehicle_id] = {
		"primary": primary.to_html(false),
		"accent": accent.to_html(false),
	}
	save_game()

func is_career_event_completed(event_id: String) -> bool:
	var completed: Array = data.get("career_completed_events", [])
	return event_id in completed

func mark_career_event_completed(event_id: String) -> void:
	var completed: Array = data.get("career_completed_events", [])
	if not (event_id in completed):
		completed.append(event_id)
		data["career_completed_events"] = completed
		save_game()

func record_best_time(track_id: String, total_time: float) -> void:
	if not data.has("best_lap_times") or typeof(data["best_lap_times"]) != TYPE_DICTIONARY:
		data["best_lap_times"] = {}
	var prev := float(data["best_lap_times"].get(track_id, 0.0))
	if prev <= 0.0 or total_time < prev:
		data["best_lap_times"][track_id] = total_time
		save_game()

func get_best_time(track_id: String) -> float:
	var times: Dictionary = data.get("best_lap_times", {})
	return float(times.get(track_id, 0.0))

func _merge_dict(target: Dictionary, source: Dictionary) -> void:
	for key in source.keys():
		if target.has(key) and typeof(target[key]) == TYPE_DICTIONARY and typeof(source[key]) == TYPE_DICTIONARY:
			_merge_dict(target[key], source[key])
		else:
			target[key] = source[key]
