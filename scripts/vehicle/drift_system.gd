class_name DriftSystem
extends Node
## Evaluates lateral slip and handbrake/drift input, returning target rear grip and drift state.

signal drift_state_changed(active: bool)

var is_drifting: bool = false
var slip_intensity: float = 0.0
var drift_duration: float = 0.0

const MIN_DRIFT_SPEED_KMH: float = 32.0

func evaluate_drift(
	delta: float,
	wants_drift: bool,
	speed_kmh: float,
	lateral_speed: float,
	steer_input: float
) -> float:
	var prev_drifting := is_drifting
	var abs_lateral := absf(lateral_speed)

	# Initiate or sustain drift when holding drift with steering at speed,
	# or when high lateral slip occurs naturally during sharp cornering.
	var manual_drift := wants_drift and speed_kmh >= MIN_DRIFT_SPEED_KMH and (absf(steer_input) > 0.12 or abs_lateral > 2.5)
	var natural_slide := speed_kmh >= 55.0 and abs_lateral > 6.5

	is_drifting = manual_drift or natural_slide

	if is_drifting:
		drift_duration += delta
		slip_intensity = clampf(abs_lateral / 14.0, 0.25, 1.0)
	else:
		drift_duration = 0.0
		slip_intensity = move_toward(slip_intensity, 0.0, delta * 4.0)

	if is_drifting != prev_drifting:
		drift_state_changed.emit(is_drifting)

	return slip_intensity
