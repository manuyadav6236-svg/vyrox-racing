class_name PlayerInputDriver
extends VehicleInputDriver
## Reads human controls from Godot InputMap actions (keyboard + Android touch buttons).

var _cached_input: VehicleInput = VehicleInput.new()

func get_vehicle_input(_delta: float) -> VehicleInput:
	if not controls_enabled:
		_cached_input.reset()
		return _cached_input

	_cached_input.throttle = Input.get_action_strength("accelerate")
	_cached_input.brake = Input.get_action_strength("brake")
	_cached_input.steer = Input.get_action_strength("steer_left") - Input.get_action_strength("steer_right")
	_cached_input.drift = Input.is_action_pressed("drift")
	_cached_input.nitro = Input.is_action_pressed("nitro")
	return _cached_input
