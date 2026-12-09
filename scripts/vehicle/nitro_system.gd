class_name NitroSystem
extends Node
## Manages nitro boost charge, burn, passive regen, and drift-bonus regen.

signal nitro_changed(normalized_amount: float)
signal nitro_state_changed(active: bool)

var capacity: float = 100.0
var charge: float = 100.0
var burn_rate: float = 26.0
var regen_rate: float = 7.5
var boost_multiplier: float = 1.48
var is_active: bool = false

const MIN_ACTIVATION_THRESHOLD: float = 8.0

func configure(data: VehicleData) -> void:
	capacity = maxf(data.nitro_capacity, 1.0)
	charge = capacity
	burn_rate = data.nitro_burn_rate
	regen_rate = data.nitro_regen_rate
	boost_multiplier = data.nitro_multiplier
	is_active = false
	nitro_changed.emit(get_ratio())

func update_nitro(delta: float, wants_nitro: bool, speed_kmh: float, is_drifting: bool) -> float:
	var prev_active := is_active

	if wants_nitro and speed_kmh > 12.0:
		if is_active and charge > 0.0:
			is_active = true
		elif not is_active and charge >= MIN_ACTIVATION_THRESHOLD:
			is_active = true
		else:
			is_active = false
	else:
		is_active = false

	if is_active:
		charge = maxf(0.0, charge - burn_rate * delta)
		if charge <= 0.01:
			charge = 0.0
			is_active = false
	else:
		var effective_regen := regen_rate * (2.4 if is_drifting else 1.0)
		charge = minf(capacity, charge + effective_regen * delta)

	if is_active != prev_active:
		nitro_state_changed.emit(is_active)

	nitro_changed.emit(get_ratio())
	return boost_multiplier if is_active else 1.0

func get_ratio() -> float:
	return clampf(charge / capacity, 0.0, 1.0)

func refill() -> void:
	charge = capacity
	is_active = false
	nitro_changed.emit(1.0)
	nitro_state_changed.emit(false)
