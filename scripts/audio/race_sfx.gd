class_name RaceSFX
extends Node
## Synthesizes countdown beeps, GO tone, lap complete chime, and race finish fanfare
## with optional AudioStream overrides for replaceable assets.

@export var custom_countdown_beep: AudioStream
@export var custom_go_sfx: AudioStream
@export var custom_lap_sfx: AudioStream
@export var custom_finish_sfx: AudioStream

var _player: AudioStreamPlayer
var _generator: AudioStreamGenerator
var _playback: AudioStreamGeneratorPlayback

var _tones: Array[Dictionary] = [] # {freq, duration, elapsed, gain}
var _phase: float = 0.0

const SAMPLE_RATE := 22050.0

func _ready() -> void:
	_player = AudioStreamPlayer.new()
	_player.bus = "SFX" if AudioServer.get_bus_index("SFX") != -1 else "Master"
	_player.volume_db = -6.0

	_generator = AudioStreamGenerator.new()
	_generator.mix_rate = SAMPLE_RATE
	_generator.buffer_length = 0.1
	_player.stream = _generator
	add_child(_player)
	_player.play()
	_playback = _player.get_stream_playback() as AudioStreamGeneratorPlayback

func play_countdown_tick() -> void:
	if custom_countdown_beep != null:
		_play_custom(custom_countdown_beep)
		return
	_queue_tone(520.0, 0.16, 0.38)

func play_go() -> void:
	if custom_go_sfx != null:
		_play_custom(custom_go_sfx)
		return
	_queue_tone(880.0, 0.34, 0.45)

func play_lap_complete() -> void:
	if custom_lap_sfx != null:
		_play_custom(custom_lap_sfx)
		return
	_queue_tone(660.0, 0.10, 0.32)
	_queue_tone(990.0, 0.18, 0.35)

func play_finish() -> void:
	if custom_finish_sfx != null:
		_play_custom(custom_finish_sfx)
		return
	_queue_tone(659.25, 0.12, 0.36)
	_queue_tone(783.99, 0.12, 0.36)
	_queue_tone(1046.5, 0.32, 0.42)

func _play_custom(stream: AudioStream) -> void:
	var one_shot := AudioStreamPlayer.new()
	one_shot.bus = _player.bus
	one_shot.stream = stream
	add_child(one_shot)
	one_shot.finished.connect(one_shot.queue_free)
	one_shot.play()

func _queue_tone(freq: float, duration: float, gain: float) -> void:
	_tones.append({
		"freq": freq,
		"duration": duration,
		"elapsed": 0.0,
		"gain": gain,
	})

func _process(_delta: float) -> void:
	if _playback == null:
		return
	var avail := _playback.get_frames_available()
	if avail <= 0:
		return

	for _i in avail:
		if _tones.is_empty():
			_playback.push_frame(Vector2.ZERO)
			continue

		var t: Dictionary = _tones[0]
		var freq: float = t["freq"]
		var dur: float = t["duration"]
		var elapsed: float = t["elapsed"]
		var gain: float = t["gain"]

		_phase = fmod(_phase + freq / SAMPLE_RATE, 1.0)
		var env := clampf(1.0 - (elapsed / dur), 0.0, 1.0)
		var s := sin(_phase * TAU) * gain * env
		_playback.push_frame(Vector2(s, s))

		elapsed += 1.0 / SAMPLE_RATE
		if elapsed >= dur:
			_tones.pop_front()
		else:
			t["elapsed"] = elapsed
