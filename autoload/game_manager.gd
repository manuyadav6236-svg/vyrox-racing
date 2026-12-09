extends Node
## Global game state, active race configuration, graphics quality, and scene transitions.

signal race_config_changed

const TOTAL_RACERS: int = 8
const DEFAULT_LAPS: int = 3

var selected_vehicle_id: String = "vyrox_gt"
var selected_track_id: String = "neon_apex"
var race_laps: int = DEFAULT_LAPS
var is_career_event: bool = false
var active_career_event_id: String = ""
var active_career_required_rank: int = 3
var active_career_bonus_credits: int = 0

var online_service: OnlineServiceInterface = OnlineServiceInterface.new()

func _ready() -> void:
	if SaveManager:
		selected_vehicle_id = String(SaveManager.data.get("selected_vehicle_id", "vyrox_gt"))
		selected_track_id = String(SaveManager.data.get("selected_track_id", "neon_apex"))
		var quality := int(SaveManager.data.get("settings", {}).get("graphics_quality", 1))
		apply_graphics_quality(quality)

func apply_graphics_quality(quality: int) -> void:
	var vp := get_viewport()
	if vp == null:
		return
	match clampi(quality, 0, 2):
		0: # Low (Max Android battery/FPS)
			vp.scaling_3d_scale = 0.75
			vp.msaa_3d = Viewport.MSAA_DISABLED
		1: # Medium (Balanced)
			vp.scaling_3d_scale = 0.90
			vp.msaa_3d = Viewport.MSAA_2X
		2: # High (Sharpest)
			vp.scaling_3d_scale = 1.0
			vp.msaa_3d = Viewport.MSAA_4X

func change_scene(scene_path: String) -> void:
	if not ResourceLoader.exists(scene_path):
		push_error("GameManager: Scene does not exist: %s" % scene_path)
		return
	get_tree().change_scene_to_file(scene_path)

func set_selected_vehicle(vehicle_id: String) -> void:
	selected_vehicle_id = vehicle_id
	SaveManager.data["selected_vehicle_id"] = vehicle_id
	SaveManager.save_game()
	race_config_changed.emit()

func set_selected_track(track_id: String) -> void:
	selected_track_id = track_id
	SaveManager.data["selected_track_id"] = track_id
	SaveManager.save_game()
	race_config_changed.emit()

func start_quick_race(track_id: String, laps: int) -> void:
	is_career_event = false
	active_career_event_id = ""
	set_selected_track(track_id)
	race_laps = maxi(1, laps)
	var track := TrackCatalog.get_track_by_id(track_id)
	if track != null and not track.scene_path.is_empty():
		change_scene(track.scene_path)

func start_career_event(event: Dictionary) -> void:
	is_career_event = true
	active_career_event_id = String(event.get("id", ""))
	active_career_required_rank = int(event.get("required_rank", 3))
	active_career_bonus_credits = int(event.get("bonus_credits", 2000))
	var track_id := String(event.get("track_id", "neon_apex"))
	set_selected_track(track_id)
	race_laps = int(event.get("laps", DEFAULT_LAPS))
	var track := TrackCatalog.get_track_by_id(track_id)
	if track != null and not track.scene_path.is_empty():
		change_scene(track.scene_path)
