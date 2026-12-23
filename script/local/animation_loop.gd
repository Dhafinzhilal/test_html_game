class_name AnimationLoop
extends Node

signal finished

@export var player: AnimationPlayer
@export var animation: StringName = &""
@export var loop_start := 0.0
@export var loop_end := 0.0

var _active := false
var _looping := false
var _saved_mode := AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_IDLE

func _ready() -> void:
	set_process(false)

func is_running() -> bool:
	return _active

func start() -> void:
	if _active or not player or not player.has_animation(animation):
		return
	_saved_mode = player.callback_mode_process
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	player.play(animation)
	player.advance(0.0)
	_active = true
	_looping = true
	set_process(true)

func release() -> void:
	if not _looping:
		return
	_looping = false
	_jump(loop_end)

func _process(delta: float) -> void:
	var next := player.current_animation_position + delta * player.speed_scale
	if _looping and next >= loop_end:
		_jump(loop_start + fmod(next - loop_end, loop_end - loop_start))
		return
	player.advance(delta)
	if not player.is_playing():
		_finish()

func _jump(time: float) -> void:
	if time < player.current_animation_position:
		player.seek(0.0, true)
	player.seek(time, true)

func _finish() -> void:
	_active = false
	_looping = false
	set_process(false)
	player.callback_mode_process = _saved_mode
	finished.emit()
