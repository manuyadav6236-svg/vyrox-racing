extends Node
## Centralized audio bus controller, UI click SFX, and procedural ambient music
## with replaceable AudioStream slot for external royalty-free music assets.

@export var custom_music_stream: AudioStream

var master_volume: float = 0.85
var music_volume: float = 0.70
var sfx_volume: float = 0.90

var _music_player: AudioStreamPlayer
var _music_playback: AudioStreamGeneratorPlayback
var _ui_player: AudioStreamPlayer
var _ui_playback: AudioStreamGeneratorPlayback

var _pad_phase_a: float = 0.0
var _pad_phase_b: float = 0.0
var _bass_phase: float = 0.0
var _beat_time: float = 0.0
var _ui_click_remaining: float = 0.0
var _ui_phase: float = 0.0

const SAMPLE_RATE := 22050.0
const BASS_NOTES := [55.0, 55.0, 65.41, 73.42, 55.0, 55.0, 82.41, 73.42] # A1-C2-D2-E2 synthwave

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if SaveManager and SaveManager.data.has("settings"):
		var s: Dictionary = SaveManager.data["settings"]
		master_volume = float(s.get("master_volume", 0.85))
		music_volume = float(s.get("music_volume", 0.70))
		sfx_volume = float(s.get("sfx_volume", 0.90))
	apply_volumes()
	_setup_music()
	_setup_ui_sfx()

func apply_volumes() -> void:
	_set_bus_volume("Master", master_volume)
	_set_bus_volume("Music", music_volume)
	_set_bus_volume("SFX", sfx_volume)

func set_custom_music(stream: AudioStream) -> void:
	custom_music_stream = stream
	if _music_player == null:
		return
	_music_playback = null
	_music_player.stream = stream
	_music_player.play()

func play_ui_click() -> void:
	_ui_click_remaining = 0.055

func _set_bus_volume(bus_name: String, linear_val: float) -> void:
	var idx := AudioServer.get_bus_index(bus_name)
	if idx == -1:
		return
	var clamped := clampf(linear_val, 0.0, 1.0)
	AudioServer.set_bus_mute(idx, clamped <= 0.001)
	AudioServer.set_bus_volume_db(idx, linear_to_db(maxf(clamped, 0.001)))

func _setup_music() -> void:
	_music_player = AudioStreamPlayer.new()
	_music_player.bus = "Music" if AudioServer.get_bus_index("Music") != -1 else "Master"
	_music_player.volume_db = -14.0

	if custom_music_stream != null:
		_music_player.stream = custom_music_stream
		add_child(_music_player)
		_music_player.play()
		return

	var gen := AudioStreamGenerator.new()
	gen.mix_rate = SAMPLE_RATE
	gen.buffer_length = 0.12
	_music_player.stream = gen
	add_child(_music_player)
	_music_player.play()
	_music_playback = _music_player.get_stream_playback() as AudioStreamGeneratorPlayback

func _setup_ui_sfx() -> void:
	_ui_player = AudioStreamPlayer.new()
	_ui_player.bus = "SFX" if AudioServer.get_bus_index("SFX") != -1 else "Master"
	_ui_player.volume_db = -10.0

	var gen := AudioStreamGenerator.new()
	gen.mix_rate = SAMPLE_RATE
	gen.buffer_length = 0.06
	_ui_player.stream = gen
	add_child(_ui_player)
	_ui_player.play()
	_ui_playback = _ui_player.get_stream_playback() as AudioStreamGeneratorPlayback

func _process(_delta: float) -> void:
	if _music_playback != null:
		var avail := _music_playback.get_frames_available()
		for _i in avail:
			_beat_time += 1.0 / SAMPLE_RATE
			var step_idx := int(_beat_time / 0.25) % BASS_NOTES.size()
			var step_local := fmod(_beat_time, 0.25) / 0.25
			var bass_freq: float = BASS_NOTES[step_idx]

			_bass_phase = fmod(_bass_phase + bass_freq / SAMPLE_RATE, 1.0)
			_pad_phase_a = fmod(_pad_phase_a + 220.0 / SAMPLE_RATE, 1.0)
			_pad_phase_b = fmod(_pad_phase_b + 329.63 / SAMPLE_RATE, 1.0)

			var bass_env := clampf(1.0 - step_local * 1.15, 0.08, 1.0)
			var bass := ((1.0 - 2.0 * _bass_phase) * 0.22 + sin(_bass_phase * TAU) * 0.28) * bass_env
			var pad := (sin(_pad_phase_a * TAU) * 0.10 + sin(_pad_phase_b * TAU) * 0.08)
			var s := clampf(bass + pad, -0.7, 0.7)
			_music_playback.push_frame(Vector2(s, s))

	if _ui_playback != null:
		var u_avail := _ui_playback.get_frames_available()
		for _j in u_avail:
			if _ui_click_remaining > 0.0:
				_ui_phase = fmod(_ui_phase + 740.0 / SAMPLE_RATE, 1.0)
				var env := clampf(_ui_click_remaining / 0.055, 0.0, 1.0)
				var click_s := sin(_ui_phase * TAU) * 0.32 * env
				_ui_playback.push_frame(Vector2(click_s, click_s))
				_ui_click_remaining -= 1.0 / SAMPLE_RATE
			else:
				_ui_playback.push_frame(Vector2.ZERO)
