class_name VehicleInputDriver
extends Node
## Base driver interface for VehicleController.
## Subclass for PlayerInputDriver (human) or AIRacerDriver (AI opponents).

var controls_enabled: bool = true

func get_vehicle_input(_delta: float) -> VehicleInput:
	return VehicleInput.new()
