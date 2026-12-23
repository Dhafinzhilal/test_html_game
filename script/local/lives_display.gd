class_name LivesDisplay
extends Node2D

enum Appear { POP, FADE, SLIDE, SPIN, NONE }
enum Break { SHAKE, DROP, SHRINK, NONE }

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

var _hearts: Array[Sprite2D] = []
var _rest: Array[Vector2] = []
var _tweens: Array[Tween] = []

func _ready() -> void:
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
