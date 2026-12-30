class_name SongPlayer
extends AudioStreamPlayer

var _web := OS.has_feature("web")
var _time := 0.0
var _last_tick := 0

func _init(song: AudioStream = null) -> void:
	stream = song
	process_priority = -1

func _ready() -> void:
	if _web:
		AudioServer.register_stream_as_sample(stream)

func _process(_delta: float) -> void:
	var tick := Time.get_ticks_usec()
	_time += (tick - _last_tick) / 1000000.0 * pitch_scale
	_last_tick = tick

func play_from(from: float) -> void:
	play(from)
	_time = from
	_last_tick = Time.get_ticks_usec()

func get_time() -> float:
	if _web:
		return _time
	return get_playback_position() + AudioServer.get_time_since_last_mix() * pitch_scale

func get_heard_time() -> float:
	return get_time() - AudioServer.get_output_latency() * pitch_scale
