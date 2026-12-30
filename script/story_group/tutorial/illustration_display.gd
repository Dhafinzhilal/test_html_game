@tool
class_name IllustrationDisplay
extends Node2D

enum Style { POP, FADE, SLIDE, SPIN, NONE }

const FRAMES := {
	&"Runner": ["run_1", "run_2", "run_3", "run_2"],
	&"Clapper": ["clap_1", "clap_2", "clap_3", "clap_2"],
}
const TILT := {
	&"Dice": [-0.18, -0.18, 0.1, 0.1, -0.06, -0.06, 0.18, 0.18],
	&"Clock": [0.1, 0.1, 0.1, 0.1, -0.1, -0.1, -0.1, -0.1],
	&"Question": [-0.1, -0.1, 0.1, 0.1],
	&"Gamepad": [-0.06, 0.06],
}
const TURN := {
	&"Cycle": -TAU / 16.0,
}

const MOVES := [Style.POP, Style.FADE, Style.SLIDE, Style.SPIN]
const SHOW_IF := {
	"appear_style": {
		"appear_duration": MOVES,
		"appear_fps": MOVES,
		"appear_trans": MOVES,
		"appear_ease": MOVES,
		"appear_slide": [Style.SLIDE],
		"appear_spin_turns": [Style.SPIN],
	},
	"disappear_style": {
		"disappear_duration": MOVES,
		"disappear_fps": MOVES,
		"disappear_trans": MOVES,
		"disappear_ease": MOVES,
		"disappear_slide": [Style.SLIDE],
		"disappear_spin_turns": [Style.SPIN],
	},
}

@export_group("Appear")
@export var appear_style := Style.POP
@export var appear_duration := 0.5
@export_range(1, 60, 1) var appear_fps := 8
@export var appear_trans: Tween.TransitionType = Tween.TRANS_BACK
@export var appear_ease: Tween.EaseType = Tween.EASE_OUT
@export var appear_slide := Vector2(0.0, 80.0)
@export var appear_spin_turns := 0.5

@export_group("Disappear")
@export var disappear_style := Style.POP
@export var disappear_duration := 0.375
@export_range(1, 60, 1) var disappear_fps := 8
@export var disappear_trans: Tween.TransitionType = Tween.TRANS_QUAD
@export var disappear_ease: Tween.EaseType = Tween.EASE_IN
@export var disappear_slide := Vector2(0.0, 80.0)
@export var disappear_spin_turns := 0.5

@export_group("Motion")
@export_range(1.0, 300.0, 0.1) var bpm := 90.0
@export_range(1, 16, 1) var motion_steps := 4
@export_range(0.0, 0.5, 0.01) var beat_pulse := 0.07

var _rest := {}
var _shown: Array[Node2D] = []
var _next := []
var _leaving := false
var _time := 0.0
var _motion_time := 0.0
var _music: AudioStreamPlayer

func _validate_property(property: Dictionary) -> void:
	InspectorFilter.apply(self, property, SHOW_IF)

func _ready() -> void:
	if Engine.is_editor_hint():
		set_process(false)
		return
	for item: Node2D in get_children():
		_rest[item] = {"position": item.position, "rotation": item.rotation, "scale": item.scale}
	_show([])

func follow(music: AudioStreamPlayer, music_bpm: float) -> void:
	_music = music
	bpm = music_bpm

func present(names: Array) -> void:
	if _shown.is_empty():
		_show(names)
		return
	_next = names
	if not _leaving:
		_leaving = true
		_time = 0.0

func dismiss() -> void:
	present([])

func _show(names: Array) -> void:
	_shown.clear()
	for item: Node2D in get_children():
		item.visible = item.name in names
		if item.visible:
			_shown.append(item)
	_leaving = false
	_time = 0.0
	set_process(not _shown.is_empty())
	_apply()

func _process(delta: float) -> void:
	_time += delta
	_motion_time += delta
	if _music and _music.playing:
		var ahead := AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()
		_motion_time = maxf(_music.get_playback_position() + ahead, 0.0)
	if _leaving and (disappear_style == Style.NONE or _disappear_progress() >= 1.0):
		_show(_next)
		return
	_apply()

func _apply() -> void:
	for item in _shown:
		if _leaving:
			_apply_style(item, disappear_style, _disappear_value(), disappear_slide, disappear_spin_turns)
		else:
			_apply_style(item, appear_style, _appear_value(), appear_slide, appear_spin_turns)
	_apply_motion(floori(_motion_time * bpm / 60.0 * motion_steps))

func _appear_value() -> float:
	var steps := maxi(roundi(appear_duration * appear_fps), 1)
	var progress := minf(floorf(_time * appear_fps) / steps, 1.0)
	return Tween.interpolate_value(0.0, 1.0, progress, 1.0, appear_trans, appear_ease)

func _disappear_progress() -> float:
	var steps := maxi(roundi(disappear_duration * disappear_fps), 1)
	return minf((floorf(_time * disappear_fps) + 1.0) / steps, 1.0)

func _disappear_value() -> float:
	return Tween.interpolate_value(1.0, -1.0, _disappear_progress(), 1.0, disappear_trans, disappear_ease)

func _apply_style(item: Node2D, style: Style, value: float, slide: Vector2, turns: float) -> void:
	var rest: Dictionary = _rest[item]
	item.position = rest.position
	item.rotation = rest.rotation
	item.scale = rest.scale
	item.modulate.a = 1.0 if style == Style.NONE else clampf(value * 2.0, 0.0, 1.0)
	match style:
		Style.POP:
			item.scale = rest.scale * maxf(value, 0.0)
		Style.FADE:
			item.modulate.a = clampf(value, 0.0, 1.0)
		Style.SLIDE:
			item.position += slide * (1.0 - value)
		Style.SPIN:
			item.scale = rest.scale * maxf(value, 0.0)
			item.rotation += turns * TAU * (1.0 - value)

func _apply_motion(step: int) -> void:
	var hit := 1.0 - float(step % motion_steps) / motion_steps
	for item in _shown:
		item.scale *= 1.0 + beat_pulse * hit * hit
		var key := item.name
		if key in FRAMES:
			item.set("part", FRAMES[key][step % FRAMES[key].size()])
		if key in TILT:
			item.rotation += TILT[key][step % TILT[key].size()]
		if key in TURN:
			item.rotation += TURN[key] * step
