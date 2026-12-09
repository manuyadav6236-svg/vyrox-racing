class_name AIRacerDriver
extends VehicleInputDriver
## Autonomous AI racer driver supporting spline path following, overtaking,
## barrier/vehicle collision avoidance, nitro/drift tactics, and stuck recovery.

@export var skill_level: float = 0.94 ## 0.85 (rookie) to 1.02 (ace)
@export var preferred_lane_offset: float = 0.0
@export var max_lane_offset: float = 7.2

var vehicle: VehicleController
var track_path: Path3D
var all_vehicles: Array[VehicleController] = []
var track_length: float = 1000.0
var race_finished: bool = false

var _cached_input: VehicleInput = VehicleInput.new()
var _current_lane_offset: float = 0.0
var _target_lane_offset: float = 0.0
var _overtake_timer: float = 0.0
var _stuck_timer: float = 0.0
var _reverse_timer: float = 0.0
var _pace_modifier: float = 1.0

func setup(
	owner_vehicle: VehicleController,
	path: Path3D,
	racers: Array[VehicleController],
	p_skill: float,
	p_lane: float
) -> void:
	vehicle = owner_vehicle
	track_path = path
	all_vehicles = racers
	skill_level = p_skill
	preferred_lane_offset = clampf(p_lane, -max_lane_offset, max_lane_offset)
	_current_lane_offset = preferred_lane_offset
	_target_lane_offset = preferred_lane_offset
	if track_path != null and track_path.curve != null:
		track_length = maxf(track_path.curve.get_baked_length(), 10.0)

func set_pace_modifier(mod: float) -> void:
	_pace_modifier = clampf(mod, 0.85, 1.12)

func get_vehicle_input(delta: float) -> VehicleInput:
	if not controls_enabled or vehicle == null or track_path == null or track_path.curve == null:
		_cached_input.reset()
		return _cached_input

	var curve := track_path.curve
	var speed_kmh := vehicle.get_speed_kmh()
	var local_pos := track_path.to_local(vehicle.global_position)
	var current_offset := curve.get_closest_offset(local_pos)

	# 1. Stuck recovery (e.g. wedged against barrier after multi-car pileup)
	if _reverse_timer > 0.0:
		_reverse_timer -= delta
		_cached_input.throttle = 0.0
		_cached_input.brake = 0.9
		_cached_input.steer = -_compute_path_steer(current_offset, 18.0)
		_cached_input.drift = false
		_cached_input.nitro = false
		return _cached_input

	if speed_kmh < 4.5:
		_stuck_timer += delta
		if _stuck_timer > 1.6:
			_stuck_timer = 0.0
			_reverse_timer = 0.95
	else:
		_stuck_timer = maxf(0.0, _stuck_timer - delta * 2.0)

	# 2. Overtaking & nearby racer collision avoidance
	var proximity_brake := 0.0
	var proximity_throttle_cap := 1.0
	_overtake_timer = maxf(0.0, _overtake_timer - delta)

	var blocker := _find_vehicle_ahead()
	if not blocker.is_empty():
		var dist: float = blocker["distance"]
		var rel_x: float = blocker["local_x"]
		if _overtake_timer <= 0.0:
			# Pick the wider open side relative to track center
			var shift_dir := -1.0 if rel_x >= 0.0 else 1.0
			var candidate := clampf(_current_lane_offset + shift_dir * 4.6, -max_lane_offset, max_lane_offset)
			if absf(candidate - _current_lane_offset) < 1.5:
				candidate = clampf(_current_lane_offset - shift_dir * 4.6, -max_lane_offset, max_lane_offset)
			_target_lane_offset = candidate
			_overtake_timer = 1.1
		if dist < 6.8:
			proximity_brake = clampf((6.8 - dist) / 4.5, 0.0, 0.75)
			proximity_throttle_cap = 0.2
		elif dist < 12.5:
			proximity_throttle_cap = 0.72
	elif _overtake_timer <= 0.0:
		_target_lane_offset = lerpf(_target_lane_offset, preferred_lane_offset, delta * 1.4)

	_current_lane_offset = lerpf(_current_lane_offset, _target_lane_offset, delta * 2.8)

	# 3. Look-ahead target steering + barrier whisker avoidance
	var look_ahead := lerpf(13.0, 29.0, clampf(speed_kmh / 240.0, 0.0, 1.0))
	var steer := _compute_path_steer(current_offset, look_ahead)
	steer = clampf(steer + _compute_barrier_avoidance(), -1.0, 1.0)

	# 4. Corner speed prediction
	var corner_angle_deg := _estimate_upcoming_corner_deg(current_offset, look_ahead * 1.85)
	var max_v := vehicle.vehicle_data.max_speed_kmh * skill_level * _pace_modifier
	if race_finished:
		max_v = 110.0

	var target_speed := max_v
	if corner_angle_deg > 42.0:
		target_speed = minf(max_v, 118.0 * skill_level)
	elif corner_angle_deg > 24.0:
		target_speed = minf(max_v, 165.0 * skill_level)
	elif corner_angle_deg > 12.0:
		target_speed = minf(max_v, 210.0 * skill_level)

	var throttle := 0.0
	var brake := proximity_brake
	if speed_kmh < target_speed - 6.0:
		throttle = minf(1.0, proximity_throttle_cap)
	elif speed_kmh > target_speed + 12.0:
		brake = maxf(brake, clampf((speed_kmh - target_speed) / 45.0, 0.25, 0.9))
	else:
		throttle = minf(0.55, proximity_throttle_cap)

	# 5. Drift & Nitro tactics
	var wants_drift := corner_angle_deg > 34.0 and speed_kmh > 105.0 and absf(steer) > 0.45
	var wants_nitro := (
		not race_finished
		and corner_angle_deg < 10.0
		and throttle > 0.85
		and proximity_brake <= 0.01
		and vehicle.get_nitro_ratio() > 0.35
		and speed_kmh > 75.0
	)

	_cached_input.throttle = throttle
	_cached_input.brake = brake
	_cached_input.steer = steer
	_cached_input.drift = wants_drift
	_cached_input.nitro = wants_nitro
	return _cached_input

func _compute_path_steer(current_offset: float, look_ahead: float) -> float:
	var curve := track_path.curve
	var target_off := fposmod(current_offset + look_ahead, track_length)
	var next_off := fposmod(target_off + 2.5, track_length)

	var p0 := track_path.to_global(curve.sample_baked(target_off, true))
	var p1 := track_path.to_global(curve.sample_baked(next_off, true))
	var tangent := (p1 - p0)
	tangent.y = 0.0
	if tangent.length_squared() < 0.0001:
		tangent = vehicle.global_basis.z
	else:
		tangent = tangent.normalized()

	var track_right := tangent.cross(Vector3.UP).normalized()
	var target_world := p0 + track_right * _current_lane_offset

	var to_target := target_world - vehicle.global_position
	to_target.y = 0.0
	if to_target.length_squared() < 0.01:
		return 0.0
	to_target = to_target.normalized()

	var fwd := vehicle.global_basis.z
	fwd.y = 0.0
	fwd = fwd.normalized()

	# Positive cross.y means target is to the LEFT (+X in VehicleBody3D space)
	var signed_angle := fwd.signed_angle_to(to_target, Vector3.UP)
	return clampf(signed_angle / deg_to_rad(32.0), -1.0, 1.0)

func _estimate_upcoming_corner_deg(current_offset: float, probe_dist: float) -> float:
	var curve := track_path.curve
	var a0 := curve.sample_baked(fposmod(current_offset + 4.0, track_length), true)
	var a1 := curve.sample_baked(fposmod(current_offset + 8.0, track_length), true)
	var b0 := curve.sample_baked(fposmod(current_offset + probe_dist, track_length), true)
	var b1 := curve.sample_baked(fposmod(current_offset + probe_dist + 4.0, track_length), true)

	var dir_a := (a1 - a0)
	var dir_b := (b1 - b0)
	dir_a.y = 0.0
	dir_b.y = 0.0
	if dir_a.length_squared() < 0.001 or dir_b.length_squared() < 0.001:
		return 0.0
	return rad_to_deg(dir_a.normalized().angle_to(dir_b.normalized()))

func _find_vehicle_ahead() -> Dictionary:
	var best_dist := 22.0
	var best_x := 0.0
	var found := false
	var my_pos := vehicle.global_position
	var my_fwd := vehicle.global_basis.z
	var my_right := vehicle.global_basis.x

	for other in all_vehicles:
		if other == null or other == vehicle or not is_instance_valid(other):
			continue
		var delta_pos := other.global_position - my_pos
		var fwd_dist := delta_pos.dot(my_fwd)
		if fwd_dist <= 1.2 or fwd_dist >= best_dist:
			continue
		var lat_dist := delta_pos.dot(my_right)
		if absf(lat_dist) < 3.4:
			best_dist = fwd_dist
			best_x = lat_dist
			found = true

	if not found:
		return {}
	return {"distance": best_dist, "local_x": best_x}

func _compute_barrier_avoidance() -> float:
	var space_state := vehicle.get_world_3d().direct_space_state
	if space_state == null:
		return 0.0

	var origin := vehicle.global_position + Vector3.UP * 0.65
	var fwd := vehicle.global_basis.z.normalized()
	var left_dir := (fwd + vehicle.global_basis.x * 0.42).normalized()
	var right_dir := (fwd - vehicle.global_basis.x * 0.42).normalized()

	var exclude: Array[RID] = []
	for v in all_vehicles:
		if v != null and is_instance_valid(v):
			exclude.append(v.get_rid())

	var left_hit := _ray_dist(space_state, origin, left_dir, 10.5, exclude)
	var right_hit := _ray_dist(space_state, origin, right_dir, 10.5, exclude)

	var avoid := 0.0
	if left_hit < 10.5:
		avoid -= (1.0 - left_hit / 10.5) * 0.75 # Steer right (-X) away from left wall
	if right_hit < 10.5:
		avoid += (1.0 - right_hit / 10.5) * 0.75 # Steer left (+X) away from right wall
	return avoid

func _ray_dist(space: PhysicsDirectSpaceState3D, origin: Vector3, dir: Vector3, length: float, exclude: Array[RID]) -> float:
	var query := PhysicsRayQueryParameters3D.create(origin, origin + dir * length)
	query.exclude = exclude
	var hit := space.intersect_ray(query)
	if hit.is_empty():
		return length
	return origin.distance_to(hit["position"])
