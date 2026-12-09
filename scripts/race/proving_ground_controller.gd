extends Node3D
## Milestone 2 Proving Ground scene coordinator.
## Wires the player VehicleController, ChaseCamera, RaceHUD, and procedural road grid texture.

@onready var player_vehicle: VehicleController = $PlayerVehicle
@onready var chase_camera: ChaseCamera = $ChaseCamera
@onready var race_hud: RaceHUD = $RaceHUD
@onready var spawn_slot_1: Marker3D = $SpawnSlots/Slot1
@onready var ground_mesh: MeshInstance3D = $Environment/Ground/GroundMesh

func _ready() -> void:
	_apply_procedural_asphalt_texture()

	if player_vehicle != null:
		if spawn_slot_1 != null:
			player_vehicle.reset_to_transform(spawn_slot_1.global_transform)
		if chase_camera != null:
			chase_camera.set_target(player_vehicle)
		if race_hud != null:
			race_hud.bind_vehicle(player_vehicle)

	if race_hud != null:
		race_hud.camera_switch_requested.connect(_on_camera_switch)
		race_hud.reset_requested.connect(_on_reset_vehicle)
		race_hud.exit_requested.connect(_on_exit_to_menu)

func _on_camera_switch() -> void:
	if chase_camera != null:
		chase_camera.cycle_mode()

func _on_reset_vehicle() -> void:
	if player_vehicle != null:
		player_vehicle.reset_upright()

func _on_exit_to_menu() -> void:
	GameManager.change_scene("res://scenes/ui/main_menu.tscn")

func _apply_procedural_asphalt_texture() -> void:
	if ground_mesh == null:
		return

	# Generate a crisp tileable asphalt + subtle futuristic grid texture in memory
	# so speed sensation is strong without external image assets.
	const TEX_SIZE := 128
	var img := Image.create(TEX_SIZE, TEX_SIZE, false, Image.FORMAT_RGBA8)
	var base := Color(0.085, 0.095, 0.135, 1.0)
	var grid := Color(0.0, 0.42, 0.56, 1.0)
	var speck := Color(0.11, 0.125, 0.175, 1.0)

	for y in TEX_SIZE:
		for x in TEX_SIZE:
			if x < 2 or y < 2:
				img.set_pixel(x, y, grid)
			elif ((x * 7 + y * 13) % 19) == 0:
				img.set_pixel(x, y, speck)
			else:
				img.set_pixel(x, y, base)

	var tex := ImageTexture.create_from_image(img)
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.uv1_scale = Vector3(45, 45, 1)
	mat.roughness = 0.88
	mat.metallic = 0.08
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	ground_mesh.set_surface_override_material(0, mat)
