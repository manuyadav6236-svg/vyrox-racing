class_name VehicleInput
extends RefCounted
## Unified control packet consumed by VehicleController.
## Shared identically by both human PlayerInputDriver and future AI opponents.

var throttle: float = 0.0
var brake: float = 0.0
var steer: float = 0.0 ## +1.0 = steer left (+X), -1.0 = steer right (-X)
var drift: bool = false
var nitro: bool = false

func reset() -> void:
	throttle = 0.0
	brake = 0.0
	steer = 0.0
	drift = false
	nitro = false
