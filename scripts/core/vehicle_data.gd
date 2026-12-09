class_name VehicleData
extends Resource
## Defines vehicle specifications, handling parameters, and customization metadata.

enum VehicleClass {
	SPORTS_CAR,
	SUPERCAR,
	RACING_BIKE,
}

@export var id: String = "vyrox_gt"
@export var display_name: String = "VYROX GT-R"
@export var vehicle_class: VehicleClass = VehicleClass.SPORTS_CAR
@export var scene_path: String = ""
@export var unlock_cost: int = 0
@export var unlocked_by_default: bool = true

@export_group("Performance Stats (0.0 - 1.0 UI)")
@export_range(0.0, 1.0) var stat_speed: float = 0.72
@export_range(0.0, 1.0) var stat_acceleration: float = 0.70
@export_range(0.0, 1.0) var stat_handling: float = 0.75
@export_range(0.0, 1.0) var stat_nitro: float = 0.68

@export_group("Physics Tuning")
@export var max_speed_kmh: float = 240.0
@export var engine_force: float = 2600.0
@export var brake_force: float = 3400.0
@export var reverse_force: float = 1400.0
@export var max_steer_angle_deg: float = 28.0
@export var steer_speed: float = 6.0
@export var drift_grip_factor: float = 0.78
@export var normal_grip_factor: float = 0.96
@export var nitro_multiplier: float = 1.45
@export var nitro_capacity: float = 100.0
@export var nitro_burn_rate: float = 28.0
@export var nitro_regen_rate: float = 8.0
@export var downforce: float = 35.0
@export var lean_angle_deg: float = 0.0 ## Non-zero for racing bikes.

@export_group("Chassis & Suspension")
@export var vehicle_mass: float = 1350.0
@export var front_grip_slip: float = 3.2
@export var rear_grip_slip: float = 2.9
@export var rear_drift_slip: float = 1.15
@export var suspension_travel: float = 0.22
@export var suspension_stiffness: float = 42.0
@export var damping_compression: float = 0.85
@export var damping_relaxation: float = 0.90

@export_group("Visual Customization Defaults")
@export var primary_color: Color = Color(0.0, 0.75, 1.0, 1.0)
@export var accent_color: Color = Color(0.55, 0.36, 0.96, 1.0)
@export var wheel_color: Color = Color(0.12, 0.14, 0.18, 1.0)
