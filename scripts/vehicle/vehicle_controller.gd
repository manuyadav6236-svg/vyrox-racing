class_name VehicleController
extends VehicleBody3D
## Core 3D vehicle physics controller built on Godot 4 VehicleBody3D.
## Input-agnostic: reads from any VehicleInputDriver (PlayerInputDriver or future AIRacerDriver).

signal telemetry_updated(speed_kmh: float, nitro_ratio: float, is_drifting: bool, gear: int)

@export var vehicle_data: VehicleData
@export var racer_name: String = "PLAYER"
@export var is_player: bool = true

@onready var input_driver: VehicleInputDriver = get_node_or_null("InputDriver")
@onready var nitro_system: NitroSystem = get_node_or_null("NitroSystem")
@onready var drift_system: DriftSystem = get_node_or_null("DriftSystem")
@onready var vehicle_audio: VehicleAudio = get_node_or_null("VehicleAudio")

@onready var wheel_fl: VehicleWheel3D = get_node_or_null("WheelFL")
@onready var wheel_fr: VehicleWheel3D = get_node_or_null("WheelFR")
@onready var wheel_rl: VehicleWheel3D = get_node_or_null("WheelRL")
@onready var wheel_rr: VehicleWheel3D = get_node_or_null("WheelRR")

@onready var tail_lights: MeshInstance3D = get_node_or_null("VisualRoot/TailLights")
@onready var nitro_flames: Node3D = get_node_or_null("VisualRoot/NitroFlames")
@onready var nitro_particles_l: GPUParticles3D = get_node_or_null("VisualRoot/NitroFlames/NitroParticlesL")
@onready var nitro_particles_r: GPUParticles3D = get_node_or_null("VisualRoot/NitroFlames/NitroParticlesR")
@onready var drift_particles_l: GPUParticles3D = get_node_or_null("VisualRoot/DriftParticlesL")
@onready var drift_particles_r: GPUParticles3D = get_node_or_null("VisualRoot/DriftParticlesR")

var _current_steer: float = 0.0
var _spawn_transform: Transform3D
var _tail_mat: StandardMaterial3D
var _gear: int = 1
var _rpm_norm: float = 0.1

func _ready() -> void:
	_spawn_transform = global_transform
	if vehicle_data == null:
		vehicle_data = VehicleData.new()

	_apply_vehicle_data()
	_setup_visual_materials()

	var save_mgr := get_node_or_null("/root/SaveManager")
	if is_player and save_mgr != null:
		var cols: Dictionary = save_mgr.get_vehicle_colors(vehicle_data.id, vehicle_data.primary_color, vehicle_data.accent_color)
		apply_livery_colors(cols["primary"], cols["accent"])

	if vehicle_audio != null:
		vehicle_audio.enabled = is_player

func _apply_vehicle_data() -> void:
	mass = vehicle_data.vehicle_mass
	center_of_mass_mode = RigidBody3D.CENTER_OF_MASS_MODE_CUSTOM
	center_of_mass = Vector3(0.0, -0.32, 0.1)

	for wheel in _get_all_wheels():
		wheel.suspension_travel = vehicle_data.suspension_travel
		wheel.suspension_stiffness = vehicle_data.suspension_stiffness
		wheel.damping_compression = vehicle_data.damping_compression
		wheel.damping_relaxation = vehicle_data.damping_relaxation

	if wheel_fl:
		wheel_fl.wheel_friction_slip = vehicle_data.front_grip_slip
	if wheel_fr:
		wheel_fr.wheel_friction_slip = vehicle_data.front_grip_slip
	if wheel_rl:
		wheel_rl.wheel_friction_slip = vehicle_data.rear_grip_slip
	if wheel_rr:
		wheel_rr.wheel_friction_slip = vehicle_data.rear_grip_slip

	if nitro_system:
		nitro_system.configure(vehicle_data)

func _setup_visual_materials() -> void:
	if tail_lights != null:
		var mat := tail_lights.get_active_material(0)
		if mat is StandardMaterial3D:
			_tail_mat = mat.duplicate() as StandardMaterial3D
			tail_lights.set_surface_override_material(0, _tail_mat)

	if nitro_flames != null:
		nitro_flames.visible = false

func apply_livery_colors(primary: Color, accent: Color) -> void:
	var body_mat := StandardMaterial3D.new()
	body_mat.albedo_color = primary
	body_mat.metallic = 0.78
	body_mat.roughness = 0.22

	for node_name in ["VisualRoot/LowerBody", "VisualRoot/SpoilerWing", "VisualRoot/BikeFairing", "VisualRoot/FrontCanopy"]:
		var mesh := get_node_or_null(node_name) as MeshInstance3D
		if mesh != null:
			mesh.set_surface_override_material(0, body_mat)

	var trim_mat := StandardMaterial3D.new()
	trim_mat.albedo_color = accent
	trim_mat.emission_enabled = true
	trim_mat.emission = accent
	trim_mat.emission_energy_multiplier = 2.2

	for trim_name in ["VisualRoot/NeonTrimL", "VisualRoot/NeonTrimR", "VisualRoot/NeonStrip"]:
		var trim := get_node_or_null(trim_name) as MeshInstance3D
		if trim != null:
			trim.set_surface_override_material(0, trim_mat)

func set_input_driver(new_driver: VehicleInputDriver) -> void:
	if input_driver != null and input_driver.get_parent() == self:
		input_driver.queue_free()
	input_driver = new_driver
	input_driver.name = "InputDriver"
	add_child(input_driver)

func set_controls_enabled(enabled: bool) -> void:
	if input_driver != null:
		input_driver.controls_enabled = enabled

func reset_to_transform(target_transform: Transform3D) -> void:
	linear_velocity = Vector3.ZERO
	angular_velocity = Vector3.ZERO
	global_transform = target_transform
	engine_force = 0.0
	brake = 0.0
	steering = 0.0
	_current_steer = 0.0
	if nitro_system:
		nitro_system.refill()

func reset_upright() -> void:
	var pos := global_position + Vector3(0.0, 1.2, 0.0)
	var forward := global_basis.z
	forward.y = 0.0
	if forward.length_squared() < 0.001:
		forward = Vector3.FORWARD
	else:
		forward = forward.normalized()
	var basis_upright := Basis.looking_at(-forward, Vector3.UP)
	reset_to_transform(Transform3D(basis_upright, pos))

func _physics_process(delta: float) -> void:
	var ctrl := input_driver.get_vehicle_input(delta) if input_driver != null else VehicleInput.new()

	var forward_vec := global_basis.z
	var right_vec := global_basis.x
	var forward_speed_ms := linear_velocity.dot(forward_vec)
	var lateral_speed_ms := linear_velocity.dot(right_vec)
	var speed_kmh := absf(forward_speed_ms) * 3.6

	# 1. Drift evaluation
	var drift_intensity := 0.0
	var is_drifting := false
	if drift_system != null:
		drift_intensity = drift_system.evaluate_drift(delta, ctrl.drift, speed_kmh, lateral_speed_ms, ctrl.steer)
		is_drifting = drift_system.is_drifting

	# 2. Nitro boost evaluation
	var nitro_mult := 1.0
	var nitro_active := false
	var nitro_ratio := 1.0
	if nitro_system != null:
		nitro_mult = nitro_system.update_nitro(delta, ctrl.nitro, speed_kmh, is_drifting)
		nitro_active = nitro_system.is_active
		nitro_ratio = nitro_system.get_ratio()

	# 3. Speed-sensitive steering
	var speed_factor := clampf(speed_kmh / maxf(vehicle_data.max_speed_kmh, 1.0), 0.0, 1.0)
	var max_steer_rad := deg_to_rad(vehicle_data.max_steer_angle_deg) * lerpf(1.0, 0.44, speed_factor)
	if is_drifting:
		max_steer_rad *= 1.18
	var target_steer := ctrl.steer * max_steer_rad
	_current_steer = move_toward(_current_steer, target_steer, vehicle_data.steer_speed * delta)
	steering = _current_steer

	# 4. Rear wheel grip modulation for drifting
	var target_rear_slip := lerpf(vehicle_data.rear_grip_slip, vehicle_data.rear_drift_slip, drift_intensity)
	if wheel_rl:
		wheel_rl.wheel_friction_slip = move_toward(wheel_rl.wheel_friction_slip, target_rear_slip, delta * 8.0)
	if wheel_rr:
		wheel_rr.wheel_friction_slip = move_toward(wheel_rr.wheel_friction_slip, target_rear_slip, delta * 8.0)

	# 5. Engine, Braking, Reverse & Top-Speed Limiter
	var effective_top_kmh := vehicle_data.max_speed_kmh * (1.22 if nitro_active else 1.0)
	var applied_engine := 0.0
	var applied_brake := 0.0

	if ctrl.brake > 0.05:
		if forward_speed_ms > 1.8:
			# Active braking while moving forward
			applied_brake = vehicle_data.brake_force * ctrl.brake
			apply_central_force(-forward_vec * (mass * 7.5 * ctrl.brake))
		else:
			# Reverse gear
			if speed_kmh < 65.0:
				applied_engine = -vehicle_data.reverse_force * ctrl.brake
	elif ctrl.throttle > 0.05 or nitro_active:
		if forward_speed_ms < -1.8:
			applied_brake = vehicle_data.brake_force * 0.85
		else:
			var throttle_amt := maxf(ctrl.throttle, 1.0 if nitro_active else 0.0)
			if speed_kmh < effective_top_kmh:
				var top_taper := clampf(1.0 - pow(speed_kmh / effective_top_kmh, 3.0), 0.08, 1.0)
				applied_engine = vehicle_data.engine_force * throttle_amt * nitro_mult * top_taper
				if nitro_active:
					apply_central_force(forward_vec * (mass * 9.5))
			else:
				applied_engine = 0.0
	else:
		# Mild rolling resistance when coasting
		applied_brake = 2.5

	engine_force = applied_engine
	brake = applied_brake

	# 6. Drift yaw assist & downforce stabilization
	if is_drifting and absf(ctrl.steer) > 0.1 and _is_grounded():
		apply_torque(Vector3.UP * ctrl.steer * mass * 2.1)

	if _is_grounded():
		apply_central_force(-global_basis.y * vehicle_data.downforce * speed_factor * (mass / 100.0))

	# Gentle anti-roll stabilization
	var up_dot := global_basis.y.dot(Vector3.UP)
	if up_dot < 0.92:
		var correction_axis := global_basis.y.cross(Vector3.UP)
		apply_torque(correction_axis * mass * 6.5)

	# Motorcycle lean animation for Racing Bikes
	if vehicle_data.lean_angle_deg > 0.0:
		var visual_root := get_node_or_null("VisualRoot") as Node3D
		if visual_root != null:
			var steer_norm := clampf(_current_steer / maxf(deg_to_rad(vehicle_data.max_steer_angle_deg), 0.01), -1.0, 1.0)
			var lean_scale := clampf(speed_kmh / 90.0, 0.0, 1.0)
			var target_lean := -steer_norm * deg_to_rad(vehicle_data.lean_angle_deg) * lean_scale
			visual_root.rotation.z = lerpf(visual_root.rotation.z, target_lean, 1.0 - exp(-9.0 * delta))

	# 7. Gear & RPM calculation for HUD + Audio
	_update_gear_and_rpm(speed_kmh, nitro_active)
	_update_visual_fx(ctrl.brake > 0.05, nitro_active, is_drifting, drift_intensity)

	if vehicle_audio != null and is_player:
		vehicle_audio.update_telemetry(_rpm_norm, ctrl.throttle, nitro_active, drift_intensity, ctrl.brake)

	telemetry_updated.emit(speed_kmh, nitro_ratio, is_drifting, _gear)

func _update_gear_and_rpm(speed_kmh: float, nitro_active: bool) -> void:
	var top := maxf(vehicle_data.max_speed_kmh, 1.0)
	var ratio := clampf(speed_kmh / top, 0.0, 1.2)
	if ratio < 0.18:
		_gear = 1
		_rpm_norm = lerpf(0.18, 0.92, ratio / 0.18)
	elif ratio < 0.38:
		_gear = 2
		_rpm_norm = lerpf(0.38, 0.94, (ratio - 0.18) / 0.20)
	elif ratio < 0.58:
		_gear = 3
		_rpm_norm = lerpf(0.42, 0.95, (ratio - 0.38) / 0.20)
	elif ratio < 0.78:
		_gear = 4
		_rpm_norm = lerpf(0.45, 0.96, (ratio - 0.58) / 0.20)
	elif ratio < 0.95:
		_gear = 5
		_rpm_norm = lerpf(0.48, 0.98, (ratio - 0.78) / 0.17)
	else:
		_gear = 6
		_rpm_norm = lerpf(0.55, 1.0, clampf((ratio - 0.95) / 0.25, 0.0, 1.0))

	if nitro_active:
		_rpm_norm = maxf(_rpm_norm, 0.88)

func _update_visual_fx(braking: bool, nitro_active: bool, is_drifting: bool, _drift_intensity: float) -> void:
	if _tail_mat != null:
		_tail_mat.emission_energy_multiplier = 4.2 if braking else 1.3

	if nitro_flames != null:
		nitro_flames.visible = nitro_active
	if nitro_particles_l != null:
		nitro_particles_l.emitting = nitro_active
	if nitro_particles_r != null:
		nitro_particles_r.emitting = nitro_active

	var emit_smoke := is_drifting and _is_grounded()
	if drift_particles_l != null:
		drift_particles_l.emitting = emit_smoke
	if drift_particles_r != null:
		drift_particles_r.emitting = emit_smoke

func _is_grounded() -> bool:
	for wheel in _get_all_wheels():
		if wheel.is_in_contact():
			return true
	return false

func _get_all_wheels() -> Array[VehicleWheel3D]:
	var result: Array[VehicleWheel3D] = []
	for w in [wheel_fl, wheel_fr, wheel_rl, wheel_rr]:
		if w != null:
			result.append(w)
	return result

func get_speed_kmh() -> float:
	return absf(linear_velocity.dot(global_basis.z)) * 3.6

func get_gear() -> int:
	return _gear

func get_nitro_ratio() -> float:
	return nitro_system.get_ratio() if nitro_system != null else 0.0

func is_drifting() -> bool:
	return drift_system.is_drifting if drift_system != null else false

func is_nitro_active() -> bool:
	return nitro_system.is_active if nitro_system != null else false
