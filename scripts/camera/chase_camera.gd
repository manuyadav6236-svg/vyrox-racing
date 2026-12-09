class_name ChaseCamera
extends Camera3D
## Smooth third-person follow camera with dynamic speed FOV, nitro pullback, and mode switching.

enum CameraMode {
	CHASE,
	FAR_CHASE,
	HOOD,
}

@export var target_path: NodePath
@export var follow_distance: float = 6.4
@export var follow_height: float = 2.55
@export var look_ahead_distance: float = 7.5
@export var position_smoothness: float = 9.5
@export var rotation_smoothness: float = 11.0
@export var base_fov: float = 72.0
@export var max_speed_fov: float = 88.0

var target: VehicleController
var mode: CameraMode = CameraMode.CHASE
var _current_look_target: Vector3 = Vector3.ZERO
var _initialized: bool = false

func _ready() -> void:
	if not target_path.is_empty():
		target = get_node_or_null(target_path) as VehicleController
	fov = base_fov

func set_target(vehicle: VehicleController) -> void:
	target = vehicle
	_initialized = false

func cycle_mode() -> void:
	mode = ((mode + 1) % 3) as CameraMode
	_initialized = false

func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("camera_switch"):
		cycle_mode()

func _physics_process(delta: float) -> void:
	if target == null or not is_instance_valid(target):
		return

	var forward := target.global_basis.z
	var flat_forward := Vector3(forward.x, 0.0, forward.z)
	if flat_forward.length_squared() < 0.001:
		flat_forward = Vector3.FORWARD
	else:
		flat_forward = flat_forward.normalized()

	var speed_kmh := target.get_speed_kmh()
	var nitro_active := target.is_nitro_active()
	var speed_ratio := clampf(speed_kmh / 260.0, 0.0, 1.0)

	# Dynamic FOV
	var target_fov := lerpf(base_fov, max_speed_fov, speed_ratio) + (5.5 if nitro_active else 0.0)
	fov = lerpf(fov, target_fov, 1.0 - exp(-6.5 * delta))

	if mode == CameraMode.HOOD:
		var hood_pos := target.global_transform * Vector3(0.0, 1.38, 0.72)
		var hood_look := target.global_transform * Vector3(0.0, 1.25, 16.0)
		global_position = hood_pos
		look_at(hood_look, Vector3.UP)
		return

	var dist := follow_distance if mode == CameraMode.CHASE else follow_distance * 1.32
	var height := follow_height if mode == CameraMode.CHASE else follow_height * 1.28
	if nitro_active:
		dist += 0.65

	# Follow behind the vehicle (-Z in VehicleBody3D space)
	var desired_pos := target.global_position - flat_forward * dist + Vector3.UP * height
	var desired_look := target.global_position + flat_forward * look_ahead_distance + Vector3.UP * 1.15

	# Prevent camera from dipping below vehicle floor level
	desired_pos.y = maxf(desired_pos.y, target.global_position.y + 1.1)

	if not _initialized:
		global_position = desired_pos
		_current_look_target = desired_look
		_initialized = true
	else:
		var pos_alpha := 1.0 - exp(-position_smoothness * delta)
		var look_alpha := 1.0 - exp(-rotation_smoothness * delta)
		global_position = global_position.lerp(desired_pos, pos_alpha)
		_current_look_target = _current_look_target.lerp(desired_look, look_alpha)

	look_at(_current_look_target, Vector3.UP)
