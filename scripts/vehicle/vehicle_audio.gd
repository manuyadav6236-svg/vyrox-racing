class_name VehicleAudio
extends Node
## Lightweight procedural vehicle synthesizer (engine, nitro boost, drift/brake screech)
## with optional replaceable AudioStream overrides for external royalty-free assets.

@export var enabled: bool = true
@export var custom_engine_stream: AudioStream
@export var custom_nitro_stream: AudioStream
@export var custom_drift_stream: AudioStream

var _player: AudioStreamPlayer
var _generator: AudioStreamGenerator
var _playback: AudioStreamGeneratorPlayback

var _engine_phase: float = 0.0
var _engine_phase2: float = 0.0
var _noise_seed: int = 1337
var _rpm_norm: float = 0.0
var _throttle: float = 0.0
var _nitro_active: bool = false
var _drift_intensity: float = 0.0
var _brake_intensity: float = 0.0

const SAMPLE_RATE := 22050.0

func _ready() -> void:
	if not enabled:
		return

	_player = AudioStreamPlayer.new()
	_player.bus = "SFX" if AudioServer.get_bus_index("SFX") != -1 else "Master"
	_player.volume_db = -10.0

	if custom_engine_stream != null:
		_player.stream = custom_engine_stream
		add_child(_player)
		_player.play()
		return

	_generator = AudioStreamGenerator.new()
	_generator.mix_rate = SAMPLE_RATE
	_generator.buffer_length = 0.08
	_player.stream = _generator
	add_child(_player)
	_player.play()
	_playback = _player.get_stream_playback() as AudioStreamGeneratorPlayback

func update_telemetry(
	rpm_norm: float,
	throttle: float,
	nitro_active: bool,
	drift_intensity: float,
	brake_intensity: float
) -> void:
	_rpm_norm = clampf(rpm_norm, 0.0, 1.0)
	_throttle = clampf(throttle, 0.0, 1.0)
	_nitro_active = nitro_active
	_drift_intensity = clampf(drift_intensity, 0.0, 1.0)
	_brake_intensity = clampf(brake_intensity, 0.0, 1.0)

func _process(_delta: float) -> void:
	if not enabled or _playback == null:
		return

	var frames_available := _playback.get_frames_available()
	if frames_available <= 0:
		return

	var base_freq := lerpf(54.0, 195.0, _rpm_norm)
	if _nitro_active:
		base_freq *= 1.18
	var phase_inc := base_freq / SAMPLE_RATE
	var phase_inc2 := (base_freq * 2.02) / SAMPLE_RATE
	var engine_gain := lerpf(0.14, 0.30, maxf(_throttle, _rpm_norm * 0.7))

	var i := 0
	while i < frames_available:
		_engine_phase = fmod(_engine_phase + phase_inc, 1.0)
		_engine_phase2 = fmod(_engine_phase2 + phase_inc2, 1.0)

		var wave1 := sin(_engine_phase * TAU)
		var wave2 := sin(_engine_phase2 * TAU) * 0.45
		var sub := (1.0 - 2.0 * _engine_phase) * 0.25 # Soft saw harmonic
		var sample := tanh((wave1 + wave2 + sub) * 1.4) * engine_gain

		if _nitro_active or _drift_intensity > 0.05 or _brake_intensity > 0.2:
			_noise_seed = (_noise_seed * 1103515245 + 12345) & 0x7fffffff
			var white := (float(_noise_seed) / 1073741824.0) - 1.0
			if _nitro_active:
				sample += white * 0.14
			if _drift_intensity > 0.05:
				var screech := sin(_engine_phase2 * TAU * 4.5) * 0.08 + white * 0.07
				sample += screech * _drift_intensity
			elif _brake_intensity > 0.2:
				sample += white * 0.05 * _brake_intensity

		sample = clampf(sample, -0.85, 0.85)
		_playback.push_frame(Vector2(sample, sample))
		i += 1
