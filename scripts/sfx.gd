class_name Sfx
extends Node

const BGM_TRACKS := {
	"main_menu": "res://assets/audio/ost/funny_main_menu_thing_ultrafinal.wav",
	"two_deficiencies": "res://assets/audio/ost/schedule_stuff_twodeficiencies.wav",
	"three_deficiencies": "res://assets/audio/ost/schedule_stuff_threedeficiencies.wav",
	"lab": "res://assets/audio/sfx_other/lab_ambience.wav",
	"cutscene": "res://assets/audio/ost/actual_cutscene_music.wav",
	"normal": "res://assets/audio/ost/schedule_stuff_normal.wav"
}
const SFX_STREAMS := {
	"alarm": "res://assets/audio/sfx_other/sfx_alarm.mp3",
	"open_table": "res://assets/sfx_other/pageflip_for_table.wav"
}

var _player: AudioStreamPlayer
var _playback: AudioStreamGeneratorPlayback
var _bgm_player: AudioStreamPlayer
var _sfx_stream_player: AudioStreamPlayer
var _current_bgm_key: String = ""
var _stream_cache: Dictionary = {}
var _bgm_tween: Tween = null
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

	_bgm_player = AudioStreamPlayer.new()
	add_child(_bgm_player)

	_sfx_stream_player = AudioStreamPlayer.new()
	add_child(_sfx_stream_player)

	set_volume_percent(65.0)


func set_volume_percent(pct: float) -> void:
	_volume_linear = clampf(pct / 100.0, 0.0, 1.0)
	if _player != null:
		_player.volume_db = -80.0 if _volume_linear <= 0.01 else linear_to_db(_volume_linear * 0.35)
	if _bgm_player != null:
		_bgm_player.volume_db = _target_bgm_db()
	if _sfx_stream_player != null:
		_sfx_stream_player.volume_db = -80.0 if _volume_linear <= 0.01 else linear_to_db(_volume_linear * 0.75)


func get_volume_percent() -> float:
	return _volume_linear * 100.0


func get_current_bgm() -> String:
	return _current_bgm_key


func _target_bgm_db() -> float:
	if _volume_linear <= 0.01:
		return -80.0
	return linear_to_db(_volume_linear * 0.55)


func _load_cached_stream(path: String) -> AudioStream:
	if _stream_cache.has(path):
		return _stream_cache[path] as AudioStream
	var s: AudioStream = load(path) as AudioStream
	_stream_cache[path] = s
	return s


func play_bgm(track_key: String, fade_sec: float = 0.4) -> void:
	if not BGM_TRACKS.has(track_key):
		return
	if _current_bgm_key == track_key and (_bgm_player == null or _bgm_player.playing):
		return
	_current_bgm_key = track_key
	if _bgm_player == null:
		return
	var stream := _load_cached_stream(str(BGM_TRACKS[track_key]))
	if stream == null:
		return
	if stream is AudioStreamWAV:
		var wav := stream as AudioStreamWAV
		wav.loop_begin = 0
		wav.loop_end = int(wav.get_length() * wav.mix_rate)
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	elif stream is AudioStreamOggVorbis:
		(stream as AudioStreamOggVorbis).loop = true
	if _bgm_tween != null and _bgm_tween.is_valid():
		_bgm_tween.kill()
	_bgm_player.stream = stream
	var target_db := _target_bgm_db()
	if fade_sec > 0.0 and _volume_linear > 0.01:
		_bgm_player.volume_db = -36.0
		_bgm_player.play(0.0)
		_bgm_tween = create_tween()
		_bgm_tween.tween_property(_bgm_player, "volume_db", target_db, fade_sec)
	else:
		_bgm_player.volume_db = target_db
		_bgm_player.play(0.0)


func stop_bgm() -> void:
	_current_bgm_key = ""
	if _bgm_tween != null and _bgm_tween.is_valid():
		_bgm_tween.kill()
	if _bgm_player != null:
		_bgm_player.stop()


func play_sfx_stream(sfx_key: String) -> void:
	if not SFX_STREAMS.has(sfx_key):
		return
	if _sfx_stream_player == null:
		return
	var stream := _load_cached_stream(str(SFX_STREAMS[sfx_key]))
	if stream == null:
		return
	if stream is AudioStreamMP3:
		(stream as AudioStreamMP3).loop = false
	_sfx_stream_player.stream = stream
	_sfx_stream_player.play(0.0)


func stop_sfx_stream() -> void:
	if _sfx_stream_player != null and _sfx_stream_player.playing:
		_sfx_stream_player.stop()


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
