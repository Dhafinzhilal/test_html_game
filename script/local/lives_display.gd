@tool
class_name LivesDisplay
extends Node2D

enum Appear { POP, FADE, SLIDE, SPIN, NONE }
enum Break { SHAKE, DROP, SHRINK, NONE }
enum Beat { BOUNCE, PULSE, HEARTBEAT, SWAY, SQUASH, NONE }
enum Tilt { MIRROR, SAME }
enum React { NONE, SCORE, MISS }

const APPEAR_MOVES := [Appear.POP, Appear.FADE, Appear.SLIDE, Appear.SPIN]
const BREAK_MOVES := [Break.SHAKE, Break.DROP, Break.SHRINK]
const SHOW_IF := {
	"appear_style": {
		"appear_duration": APPEAR_MOVES,
		"appear_fps": APPEAR_MOVES,
		"appear_trans": APPEAR_MOVES,
		"appear_ease": APPEAR_MOVES,
		"appear_from_scale": [Appear.POP, Appear.SPIN],
		"appear_slide": [Appear.SLIDE],
		"appear_spin_turns": [Appear.SPIN],
	},
	"break_style": {
		"break_duration": BREAK_MOVES,
		"break_fps": BREAK_MOVES,
		"break_trans": BREAK_MOVES,
		"break_ease": BREAK_MOVES,
		"break_shake_angle": [Break.SHAKE],
		"break_shake_distance": [Break.SHAKE],
		"break_drop": [Break.DROP],
	},
	"beat_style": {
		"beat_pulse": [Beat.BOUNCE, Beat.PULSE, Beat.HEARTBEAT, Beat.SQUASH],
		"beat_tilt": [Beat.BOUNCE, Beat.SWAY],
		"beat_hop": [Beat.BOUNCE],
		"beat_slide": [Beat.SWAY],
	},
}

@export var full_texture: Texture2D
@export var broken_texture: Texture2D
@export var heart_material: Material
@export var count := 4
@export var spacing := 84.0
@export var heart_scale := 0.5
@export var volume_db := 0.0

@export_group("Appear")
@export var appear_style := Appear.POP
@export var appear_duration := 0.25
@export var appear_interval := 0.18
@export var appear_trans: Tween.TransitionType = Tween.TRANS_BACK
@export var appear_ease: Tween.EaseType = Tween.EASE_OUT
@export_range(0.0, 1.0, 0.01) var appear_from_scale := 0.0
@export var appear_slide := Vector2(0.0, -40.0)
@export var appear_spin_turns := 0.5
@export_range(0, 60, 1) var appear_fps := 0
@export var pop_sound: AudioStream
@export var pop_pitch_step := 0.08

@export_group("Break")
@export var break_style := Break.SHAKE
@export var break_duration := 0.5
@export var break_trans: Tween.TransitionType = Tween.TRANS_SINE
@export var break_ease: Tween.EaseType = Tween.EASE_OUT
@export_range(0.0, 1.0, 0.01) var break_shake_angle := 0.22
@export var break_shake_distance := 5.0
@export var break_drop := Vector2(0.0, 140.0)
@export_range(0, 60, 1) var break_fps := 0
@export var break_sound: AudioStream

@export_group("Beat")
@export var beat_style := Beat.BOUNCE
@export_range(1.0, 300.0, 0.1) var bpm := 88.0
@export var beat_intro: Array[float] = [0.0, 0.333, 1.0, 1.5, 2.0, 2.833, 4.0]
@export_range(0.0, 0.5, 0.01) var beat_pulse := 0.1
@export_range(0.0, 45.0, 0.5, "radians_as_degrees") var beat_tilt := deg_to_rad(7.0)
@export var beat_tilt_style := Tilt.SAME
@export var beat_hop := 12.0
@export var beat_slide := 16.0
@export_range(0, 16, 1) var beat_steps := 4

@export_group("React")
@export var react_beats := 2.0
@export var react_blend := 1.0
@export var score_hop := 26.0
@export_range(0.0, 0.5, 0.01) var score_stretch := 0.14
@export var miss_shake := 8.0
@export var miss_sink := 10.0
@export_range(0.0, 0.5, 0.01) var miss_shrink := 0.16

@export_group("Broken Idle")
@export var idle_duration := 2.4
@export_range(0.0, 45.0, 0.5, "radians_as_degrees") var idle_swing := deg_to_rad(6.0)
@export var idle_sag := 6.0
@export_range(0, 60, 1) var idle_fps := 8

var _hearts: Array[Sprite2D] = []
var _rest: Array[Vector2] = []
var _tweens: Array[Tween] = []
var _music: AudioStreamPlayer
var _beating := false
var _beat_time := 0.0
var _react := React.NONE
var _react_start := 0.0
var _idle_time := 0.0

func _validate_property(property: Dictionary) -> void:
	InspectorFilter.apply(self, property, SHOW_IF)

func _ready() -> void:
	if Engine.is_editor_hint():
		return
	for i in count:
		var heart := Sprite2D.new()
		heart.texture = full_texture
		heart.material = heart_material
		heart.position = Vector2((i - (count - 1) * 0.5) * spacing, 0.0)
		heart.visible = false
		add_child(heart)
		_hearts.append(heart)
		_rest.append(heart.position)
		_tweens.append(null)

func _process(delta: float) -> void:
	if not _beating:
		return
	_beat_time += delta
	_idle_time += delta
	if is_instance_valid(_music) and _music.playing:
		var ahead := AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
		_beat_time = maxf(_music.get_playback_position() + ahead * _music.pitch_scale, 0.0)
	var beat := _beat_time * bpm / 60.0
	for i in _hearts.size():
		if not _is_resting(i):
			continue
		if _hearts[i].texture == broken_texture:
			_apply_idle(i, _idle_time)
		else:
			_apply_beat(i, _intro_beat(beat))
			_apply_react(i, beat - _react_start)

func start_beat(music: AudioStreamPlayer, music_bpm: float) -> void:
	_music = music
	bpm = music_bpm
	_beat_time = 0.0
	_beating = true

func react(won: bool) -> void:
	_react = React.SCORE if won else React.MISS
	_react_start = roundf(_beat_time * bpm / 60.0)

func show_all() -> void:
	for i in _hearts.size():
		_hearts[i].texture = full_texture
		_play(pop_sound, 1.0 + i * pop_pitch_step)
		_animate(i, false, 0.0, 1.0)
		await get_tree().create_timer(appear_interval).timeout

func show_instant() -> void:
	for i in _hearts.size():
		if _tweens[i]:
			_tweens[i].kill()
		_hearts[i].texture = full_texture
		_apply(i, false, 1.0)

func hide_all() -> void:
	for i in _hearts.size():
		_animate(i, false, 1.0, 0.0)
	await get_tree().create_timer(appear_duration).timeout
	for heart in _hearts:
		heart.visible = false

func break_heart(index := -1) -> void:
	index = posmod(index, _hearts.size())
	_hearts[index].texture = broken_texture
	_play(break_sound, 1.0)
	await _animate(index, true, 0.0, 1.0)

func restore_heart(index := -1) -> void:
	index = posmod(index, _hearts.size())
	_hearts[index].texture = full_texture
	_play(pop_sound, 1.3)
	await _animate(index, false, 0.0, 1.0)

func _animate(index: int, breaking: bool, from: float, to: float) -> void:
	if _tweens[index]:
		_tweens[index].kill()
	var duration := break_duration if breaking else appear_duration
	var instant := break_style == Break.NONE if breaking else appear_style == Appear.NONE
	if instant or duration <= 0.0:
		_apply(index, breaking, to)
		return
	_apply(index, breaking, from)
	var tween := create_tween()
	_tweens[index] = tween
	var trans := break_trans if breaking else appear_trans
	var ease_type := break_ease if breaking else appear_ease
	tween.tween_method(_step.bind(index, breaking, duration), from, to, duration).set_trans(trans).set_ease(ease_type)
	await tween.finished
	_apply(index, breaking, to)

func _step(progress: float, index: int, breaking: bool, duration: float) -> void:
	var fps := break_fps if breaking else appear_fps
	var value := progress
	if fps > 0:
		var steps := maxi(roundi(duration * fps), 1)
		value = floorf(progress * steps) / steps
	_apply(index, breaking, value)

func _apply(index: int, breaking: bool, value: float) -> void:
	var heart := _hearts[index]
	var base := Vector2.ONE * heart_scale
	heart.visible = true
	heart.position = _rest[index]
	heart.rotation = 0.0
	heart.scale = base
	heart.modulate.a = 1.0
	if breaking:
		_apply_break(heart, base, value)
	else:
		_apply_appear(heart, base, value)

func _apply_appear(heart: Sprite2D, base: Vector2, value: float) -> void:
	var fade := clampf(value * 2.0, 0.0, 1.0)
	match appear_style:
		Appear.POP:
			heart.scale = base * lerpf(appear_from_scale, 1.0, value)
			heart.modulate.a = fade
		Appear.FADE:
			heart.modulate.a = clampf(value, 0.0, 1.0)
		Appear.SLIDE:
			heart.position += appear_slide * (1.0 - value)
			heart.modulate.a = fade
		Appear.SPIN:
			heart.scale = base * lerpf(appear_from_scale, 1.0, value)
			heart.rotation = appear_spin_turns * TAU * (1.0 - value)
			heart.modulate.a = fade
		Appear.NONE:
			heart.modulate.a = 1.0 if value >= 1.0 else 0.0

func _apply_break(heart: Sprite2D, base: Vector2, value: float) -> void:
	match break_style:
		Break.SHAKE:
			var swing := sin(value * TAU * 2.0) * (1.0 - value)
			heart.rotation = swing * break_shake_angle
			heart.position.x += swing * break_shake_distance
			heart.scale = base * lerpf(1.3, 1.0, value)
		Break.DROP:
			heart.position += break_drop * value
			heart.rotation = value * 0.6
			heart.modulate.a = 1.0 - clampf(value, 0.0, 1.0)
		Break.SHRINK:
			heart.scale = base * maxf(1.0 - value, 0.0)
			heart.rotation = value * 0.8
			heart.modulate.a = 1.0 - clampf(value, 0.0, 1.0)

func _is_resting(index: int) -> bool:
	var tween := _tweens[index]
	return _hearts[index].visible and (tween == null or not tween.is_running())

func _intro_beat(beat: float) -> float:
	var last := beat_intro.size() - 1
	for i in last:
		if beat < beat_intro[i + 1]:
			return beat_intro[last] - last + i + inverse_lerp(beat_intro[i], beat_intro[i + 1], beat)
	return beat

func _apply_beat(index: int, beat: float) -> void:
	var heart := _hearts[index]
	var phase := _snap(fposmod(beat, 1.0), beat_steps)
	var hit := (1.0 - phase) * (1.0 - phase)
	var side := (1.0 if posmod(floori(beat), 2) == 0 else -1.0) * _side(index)
	var pulse := Vector2.ZERO
	heart.rotation = 0.0
	heart.position = _rest[index]
	match beat_style:
		Beat.BOUNCE:
			pulse = Vector2.ONE * hit
			heart.rotation = side * beat_tilt * lerpf(0.6, 1.0, hit)
			heart.position.y -= beat_hop * hit
		Beat.PULSE:
			pulse = Vector2.ONE * hit
		Beat.HEARTBEAT:
			var second := 0.7 * maxf(1.0 - absf(phase - 0.5) * 4.0, 0.0)
			pulse = Vector2.ONE * maxf(1.0 - phase * 4.0, second)
		Beat.SWAY:
			heart.rotation = side * beat_tilt * lerpf(0.6, 1.0, hit)
			heart.position.x += side * beat_slide * lerpf(0.6, 1.0, hit)
		Beat.SQUASH:
			pulse = Vector2(1.0, -1.0) * cos(phase * TAU)
	heart.scale = heart_scale * (Vector2.ONE + pulse * beat_pulse)

func _apply_react(index: int, beat: float) -> void:
	var heart := _hearts[index]
	if _react == React.SCORE and beat_tilt_style == Tilt.MIRROR:
		beat -= floorf(absf(_from_center(index))) * 0.5
	if _react == React.NONE or beat < 0.0 or beat >= react_beats + react_blend:
		return
	var weight := 1.0
	if beat > react_beats:
		weight = 1.0 - smoothstep(react_beats, react_beats + react_blend, beat)
	beat = _snap(beat, beat_steps)
	var base := Vector2.ONE * heart_scale
	var size := base
	var offset := Vector2.ZERO
	if _react == React.SCORE:
		var height := sin(fposmod(beat, 1.0) * PI)
		var stretch := score_stretch * (height * 2.0 - 1.0)
		size = base * Vector2(1.0 - stretch, 1.0 + stretch)
		offset = Vector2(0.0, -score_hop * height)
	else:
		var fear := maxf(1.0 - beat / react_beats, 0.0)
		var shake := 1.0 if posmod(roundi(beat * 4.0), 2) == 0 else -1.0
		size = base * (1.0 - miss_shrink * fear)
		heart.rotation *= 1.0 - weight
		offset = Vector2(shake * _side(index) * miss_shake, miss_sink) * fear
	heart.scale = heart.scale.lerp(size, weight)
	heart.position = heart.position.lerp(_rest[index] + offset, weight)

func _apply_idle(index: int, time: float) -> void:
	var angle := _snap(time, idle_fps) / idle_duration * TAU
	var heart := _hearts[index]
	heart.rotation = sin(angle) * idle_swing * _side(index)
	heart.position = _rest[index] + Vector2(0.0, (1.0 - cos(angle)) * 0.5 * idle_sag)

func _side(index: int) -> float:
	return signf(_from_center(index)) if beat_tilt_style == Tilt.MIRROR else 1.0

func _from_center(index: int) -> float:
	return index - (_hearts.size() - 1) * 0.5

func _snap(value: float, steps: int) -> float:
	return floorf(value * steps) / steps if steps > 0 else value

func _play(stream: AudioStream, pitch: float) -> void:
	if stream == null:
		return
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.pitch_scale = pitch
	player.volume_db = volume_db
	add_child(player)
	player.finished.connect(player.queue_free)
	player.play()
