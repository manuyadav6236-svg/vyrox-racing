class_name VehiclePreviewStage
extends Node3D
## 3D turntable showcase stage used by CinematicIntro, MainMenu, and GarageScreen.

@export var auto_rotate_speed: float = 0.42
@export var camera_distance: float = 6.2
@export var camera_height: float = 2.1

var _turntable: Node3D
var _camera_pivot: Node3D
var _camera: Camera3D
var _current_vehicle: VehicleController
var _yaw_offset: float = 0.55

func _ready() -> void:
	_build_environment()
	_build_turntable()
	_build_camera()

func _build_environment() -> void:
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	var sky := Sky.new()
	var sky_mat := ProceduralSkyMaterial.new()
	sky_mat.sky_top_color = Color(0.02, 0.03, 0.09, 1.0)
	sky_mat.sky_horizon_color = Color(0.12, 0.07, 0.25, 1.0)
	sky_mat.ground_bottom_color = Color(0.015, 0.02, 0.04, 1.0)
	sky_mat.ground_horizon_color = Color(0.06, 0.05, 0.14, 1.0)
	sky.sky_material = sky_mat
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 0.85
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.6
	world_env.environment = env
	add_child(world_env)

	var key_light := DirectionalLight3D.new()
	key_light.rotation_degrees = Vector3(-38.0, 35.0, 0.0)
	key_light.light_color = Color(0.88, 0.94, 1.0)
	key_light.light_energy = 1.45
	key_light.shadow_enabled = true
	add_child(key_light)

	var rim_light := OmniLight3D.new()
	rim_light.position = Vector3(-3.5, 2.8, -3.5)
	rim_light.light_color = Color(0.55, 0.36, 1.0)
	rim_light.light_energy = 3.2
	rim_light.omni_range = 14.0
	add_child(rim_light)

func _build_turntable() -> void:
	var floor_mesh := MeshInstance3D.new()
	var fm := PlaneMesh.new()
	fm.size = Vector2(50, 50)
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(0.035, 0.042, 0.08, 1.0)
	fmat.roughness = 0.35
	fmat.metallic = 0.4
	fm.material = fmat
	floor_mesh.mesh = fm
	add_child(floor_mesh)

	_turntable = Node3D.new()
	add_child(_turntable)

	var pad := MeshInstance3D.new()
	var pm := CylinderMesh.new()
	pm.top_radius = 3.3
	pm.bottom_radius = 3.5
	pm.height = 0.14
	pm.radial_segments = 48
	var pmat := StandardMaterial3D.new()
	pmat.albedo_color = Color(0.06, 0.08, 0.14, 1.0)
	pmat.metallic = 0.7
	pmat.roughness = 0.25
	pm.material = pmat
	pad.mesh = pm
	pad.position.y = 0.07
	_turntable.add_child(pad)

	var ring := MeshInstance3D.new()
	var rm := TorusMesh.new()
	rm.inner_radius = 3.26
	rm.outer_radius = 3.38
	rm.rings = 48
	rm.ring_segments = 12
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(0.0, 0.9, 1.0, 1.0)
	rmat.emission_enabled = true
	rmat.emission = Color(0.0, 0.9, 1.0, 1.0)
	rmat.emission_energy_multiplier = 2.4
	rm.material = rmat
	ring.mesh = rm
	ring.position.y = 0.14
	_turntable.add_child(ring)

func _build_camera() -> void:
	_camera_pivot = Node3D.new()
	add_child(_camera_pivot)
	_camera = Camera3D.new()
	_camera.fov = 52.0
	_camera.position = Vector3(0.0, camera_height, camera_distance)
	_camera_pivot.add_child(_camera)
	_camera_pivot.rotation.y = _yaw_offset
	_camera.look_at(Vector3(0.0, 0.75, 0.0), Vector3.UP)

func _process(delta: float) -> void:
	if auto_rotate_speed != 0.0:
		_yaw_offset += auto_rotate_speed * delta
	if _camera_pivot != null:
		_camera_pivot.rotation.y = _yaw_offset

func add_orbit_drag(delta_x: float) -> void:
	_yaw_offset -= delta_x * 0.008

func show_vehicle(vehicle_id: String) -> void:
	if _current_vehicle != null and is_instance_valid(_current_vehicle):
		_current_vehicle.queue_free()
		_current_vehicle = null

	var vdata := VehicleCatalog.get_vehicle_by_id(vehicle_id)
	var scene := load(vdata.scene_path) as PackedScene
	if scene == null:
		return

	var car := scene.instantiate() as VehicleController
	car.is_player = false
	car.freeze = true
	car.set_physics_process(false)
	car.set_process(false)
	if car.get_node_or_null("VehicleAudio"):
		car.get_node("VehicleAudio").enabled = false

	_turntable.add_child(car)
	car.position = Vector3(0.0, 0.18, 0.0)
	_current_vehicle = car
	apply_preview_colors(
		SaveManager.get_vehicle_colors(vdata.id, vdata.primary_color, vdata.accent_color)["primary"],
		SaveManager.get_vehicle_colors(vdata.id, vdata.primary_color, vdata.accent_color)["accent"]
	)

func apply_preview_colors(primary: Color, accent: Color) -> void:
	if _current_vehicle != null and is_instance_valid(_current_vehicle):
		_current_vehicle.apply_livery_colors(primary, accent)
