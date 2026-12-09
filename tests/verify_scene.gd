extends Node
## Headless integration verification scene for CI:
## godot --headless --path . res://tests/verify_scene.tscn

func _ready() -> void:
	var errors: Array[String] = []

	# 1. Verify Autoloads
	for al in ["SaveManager", "AudioManager", "GameManager"]:
		if get_node_or_null("/root/" + al) == null:
			errors.append("Missing autoload: " + al)

	# 2. Verify VehicleCatalog & scenes
	var vehicles := VehicleCatalog.get_all_vehicles()
	if vehicles.size() < 3:
		errors.append("Expected 3 vehicles in VehicleCatalog, got %d" % vehicles.size())
	for v in vehicles:
		var ps := load(v.scene_path) as PackedScene
		if ps == null:
			errors.append("Failed to load vehicle scene: %s" % v.scene_path)
		else:
			var inst := ps.instantiate()
			if not (inst is VehicleController):
				errors.append("Vehicle scene root is not VehicleController: %s" % v.scene_path)
			inst.free()

	# 3. Verify TrackCatalog & scenes
	var tracks := TrackCatalog.get_all_tracks()
	if tracks.size() < 2:
		errors.append("Expected 2 tracks in TrackCatalog, got %d" % tracks.size())
	for t in tracks:
		var ps := load(t.scene_path) as PackedScene
		if ps == null:
			errors.append("Failed to load track scene: %s" % t.scene_path)
		else:
			var inst := ps.instantiate()
			add_child(inst)
			# Verify RaceManager spawned 8 racers (1 player + 7 AI)
			var racers_node := inst.get_node_or_null("Racers")
			if racers_node == null or racers_node.get_child_count() != 8:
				errors.append("Track %s did not spawn 8 racers" % t.id)
			remove_child(inst)
			inst.free()

	# 4. Verify UI scenes load cleanly
	var ui_scenes: Array[String] = [
		"res://scenes/ui/cinematic_intro.tscn",
		"res://scenes/ui/main_menu.tscn",
		"res://scenes/ui/garage_screen.tscn",
		"res://scenes/ui/track_select.tscn",
		"res://scenes/ui/career_screen.tscn",
		"res://scenes/ui/settings_screen.tscn",
		"res://scenes/ui/online_hub.tscn",
		"res://scenes/ui/race_hud.tscn",
		"res://scenes/ui/race_results.tscn",
	]
	for path in ui_scenes:
		var ps := load(path) as PackedScene
		if ps == null:
			errors.append("Failed to load UI scene: %s" % path)
		else:
			var inst := ps.instantiate()
			inst.free()

	if errors.is_empty():
		print("VYROX HEADLESS VERIFICATION PASSED: 3 vehicles, 2 8-racer circuits, 9 UI scenes.")
		get_tree().quit(0)
	else:
		for e in errors:
			push_error(e)
		get_tree().quit(1)
