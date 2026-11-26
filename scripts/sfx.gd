class_name Sfx
extends Node

# Sintesis efek suara UI ringan tanpa ketergantungan file audio eksternal, dikontrol slider Volume Main Menu.

var _player: AudioStreamPlayer
var _playback: AudioStreamGeneratorPlayback
var _volume_linear: float = 0.65


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		return
	_player = AudioStreamPlayer.new()
	var gen := AudioStreamGenerator.new()
	gen.mix_rate = 22050.0
	gen.buffer_length = 0.25
	_player.stream = gen
	add_child(_player)
	_player.play()
	_playback = _player.get_stream_playback() as AudioStreamGeneratorPlayback
	set_volume_percent(65.0)


func set_volume_percent(pct: float) -> void:
	_volume_linear = clampf(pct / 100.0, 0.0, 1.0)
	if _player != null:
		_player.volume_db = -80.0 if _volume_linear <= 0.01 else linear_to_db(_volume_linear * 0.35)


func get_volume_percent() -> float:
	return _volume_linear * 100.0


func play_click() -> void:
	_push_tone(620.0, 740.0, 0.035)


func play_confirm() -> void:
	_push_tone(520.0, 880.0, 0.075)


func play_ting() -> void:
	_push_tone(880.0, 1320.0, 0.09)


func play_warn() -> void:
	_push_tone(320.0, 210.0, 0.11)


func _push_tone(freq_start: float, freq_end: float, duration: float) -> void:
	if _playback == null or _volume_linear <= 0.01:
		return
	var rate := 22050.0
	var count := mini(_playback.get_frames_available(), int(rate * duration))
	var phase := 0.0
	for i in range(count):
		var t := float(i) / float(maxi(1, count))
		var freq := lerpf(freq_start, freq_end, t)
		var env := (1.0 - t) * minf(1.0, t * 12.0)
		var sample := sin(phase * TAU) * env * 0.45
		_playback.push_frame(Vector2(sample, sample))
		phase = fmod(phase + freq / rate, 1.0)
