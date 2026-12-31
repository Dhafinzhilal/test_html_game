class_name SongPlayer
extends AudioStreamPlayer

const CATCH_UP := 0.1
const MAX_DRIFT := 0.15

var _web := OS.has_feature("web")
var _time := 0.0
var _last_tick := 0
var _latency := 0.0

func _init(song: AudioStream = null) -> void:
	stream = song
	bus = GameSettings.MUSIC
	process_priority = -1

func _ready() -> void:
	prepare(stream)

static func prepare(song: AudioStream) -> void:
	if song and OS.has_feature("web") and not AudioServer.is_stream_registered_as_sample(song):
		AudioServer.register_stream_as_sample(song)

func _process(_delta: float) -> void:
	var tick := Time.get_ticks_usec()
	_time += (tick - _last_tick) / 1000000.0 * pitch_scale
	_last_tick = tick
	if _web:
		_latency = lerpf(_latency, AudioServer.get_output_latency(), CATCH_UP)
		return
	if not playing:
		return
	var drift := get_playback_position() + AudioServer.get_time_since_last_mix() * pitch_scale - _time
	_time += drift if absf(drift) > MAX_DRIFT else drift * CATCH_UP

func play_from(from: float) -> void:
	play(from)
	_time = from
	_last_tick = Time.get_ticks_usec()
	_latency = AudioServer.get_output_latency()

func get_time() -> float:
	return _time

func get_heard_time() -> float:
	return get_time() - _latency * pitch_scale
