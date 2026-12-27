class_name TalkGesture
extends Node

signal settled

enum Mode { IDLE, PLAY, BLEND, EXIT }

const REST_ANIMATION := &"RESET"
const STEP := 0.125
const BLEND_STEPS := 3
const PHASE := 1.0

@export var player: AnimationPlayer
@export var eyes_path := NodePath("Rig/Body/Face/Eyes:part")

var _mode := Mode.IDLE
var _animation: Animation
var _loop := Vector2.ZERO
var _time := 0.0
var _from := {}
var _blend_time := 0.0

func is_leaving() -> bool:
	return _mode == Mode.EXIT

func talk(animation: StringName, loop: Vector2) -> void:
	player.stop(true)
	var carried := _mode == Mode.PLAY or _mode == Mode.BLEND
	var phase := fposmod(_time - _loop.x, PHASE)
	_animation = player.get_animation(animation)
	_loop = loop
	if carried:
		_from = _current_pose()
		_blend_time = 0.0
		_time = loop.x + phase
		_mode = Mode.BLEND
		_advance_blend(0.0)
	else:
		_time = 0.0
		_mode = Mode.PLAY
		_show(_pose(_time))

func leave() -> void:
	if _mode == Mode.PLAY or _mode == Mode.BLEND:
		_begin_exit()

func _process(delta: float) -> void:
	match _mode:
		Mode.PLAY:
			_advance_play(delta)
		Mode.BLEND:
			_advance_blend(delta)
		Mode.EXIT:
			_advance_exit(delta)

func _advance_play(delta: float) -> void:
	_advance_loop(delta)
	_show(_loop_pose())

func _advance_blend(delta: float) -> void:
	_advance_loop(delta)
	_blend_time += delta * player.speed_scale
	var step := int(_blend_time / STEP) + 1
	var target := _loop_pose()
	if step >= BLEND_STEPS:
		_mode = Mode.PLAY
	else:
		for path in target:
			if not target[path] is String:
				target[path] = lerp(_from[path], target[path], float(step) / BLEND_STEPS)
	_show(target)

func _advance_loop(delta: float) -> void:
	_time += delta * player.speed_scale
	if _time >= _loop.y:
		_time = _loop.x + fmod(_time - _loop.y, _loop.y - _loop.x)

func _loop_pose() -> Dictionary:
	return _pose(minf(_time, _loop.y - 0.002))

func _advance_exit(delta: float) -> void:
	_time += delta * player.speed_scale
	if _time >= _animation.length:
		_finish()
		return
	_show(_pose(_time))

func _begin_exit() -> void:
	if _animation.length <= _loop.y:
		_finish()
		return
	var current := _current_pose()
	var best := _animation.length
	var best_distance := INF
	var time := _loop.y
	while time <= _animation.length:
		var pose := _pose(time)
		var distance := 0.0
		for path in pose:
			if pose[path] is Vector2:
				distance += current[path].distance_to(pose[path])
		if distance < best_distance:
			best_distance = distance
			best = time
		time += STEP
	_time = best
	_mode = Mode.EXIT
	_show(_pose(_time))

func _finish() -> void:
	var rest_animation := player.get_animation(REST_ANIMATION)
	for track in rest_animation.get_track_count():
		var path := rest_animation.track_get_path(track)
		if path != eyes_path:
			_set_value(path, rest_animation.track_get_key_value(track, 0))
	_mode = Mode.IDLE
	settled.emit()

func _show(pose: Dictionary) -> void:
	if _mode == Mode.EXIT:
		pose.erase(eyes_path)
	_apply(pose)

func _pose(time: float) -> Dictionary:
	var rest_animation := player.get_animation(REST_ANIMATION)
	var pose := {}
	for track in rest_animation.get_track_count():
		var path := rest_animation.track_get_path(track)
		pose[path] = rest_animation.track_get_key_value(track, 0)
		var own := _animation.find_track(path, Animation.TYPE_VALUE)
		if own < 0 or _animation.track_get_key_count(own) == 0:
			continue
		for key in _animation.track_get_key_count(own):
			if _animation.track_get_key_time(own, key) > time + 0.001:
				break
			pose[path] = _animation.track_get_key_value(own, key)
	return pose

func _current_pose() -> Dictionary:
	var rest_animation := player.get_animation(REST_ANIMATION)
	var pose := {}
	for track in rest_animation.get_track_count():
		var path := rest_animation.track_get_path(track)
		pose[path] = _node(path).get_indexed(NodePath(path.get_concatenated_subnames()))
	return pose

func _apply(pose: Dictionary) -> void:
	for path in pose:
		_set_value(path, pose[path])

func _set_value(path: NodePath, value: Variant) -> void:
	_node(path).set_indexed(NodePath(path.get_concatenated_subnames()), value)

func _node(path: NodePath) -> Node:
	return player.get_node(player.root_node).get_node(NodePath(path.get_concatenated_names()))
