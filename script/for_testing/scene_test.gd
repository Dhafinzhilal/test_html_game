extends Control

signal intro_finished

@export var interlude_mode := false

const GAME_PATH := "res://source/scene/game.tscn"
const GROUP_PATH := "res://source/data/for_testing/test_group.tres"

const WAVE_ANIMATION := &"hello"
const WAVE_LOOP_START := 0.625
const WAVE_LOOP_END := 2.125

const INTRO: Array[Dictionary] = [
	{"text": "Hello!", "wave": true, "font_size": 80},
	{"text": "Well... I'll explain this quickly."},
	{"text": "This is a fast-paced game about completing microgames."},
	{"text": "The game picks a random microgame,"},
	{"text": "based on the story's theme."},
	{"text": "Follow the objective and finish it before time runs out."},
	{"text": "You have 4 lives.", "on_start": &"_show_lives"},
	{"text": "Every time you fail, you lose one.", "on_revealed": &"_lose_one"},
	{"text": "Don't worry, this isn't a hard game."},
	{"text": "Just follow the objective and you'll be fine."},
	{"text": "Alright, get ready!"},
]

@onready var _anim: AnimationPlayer = $Stage/AnimationPlayer
@onready var _bubble: BubbleChat = $BubbleChat
@onready var _body: Node2D = $Stage/Rig/Body
@onready var _lives: LivesDisplay = $Lives

var _wave := AnimationLoop.new()
var _default_font_size := 0
var is_healthlives_appear := false

func _ready() -> void:
	if interlude_mode:
		_bubble.visible = false
		return
	_wave.player = _anim
	_wave.animation = WAVE_ANIMATION
	_wave.loop_start = WAVE_LOOP_START
	_wave.loop_end = WAVE_LOOP_END
	add_child(_wave)
	_default_font_size = _bubble.font_size
	await _appear()
	await _run_intro()
	_start_game()

func _appear() -> void:
	_anim.play("appear")
	_anim.advance(0.0)
	await _anim.animation_finished

func _run_intro() -> void:
	for line in INTRO:
		await _say(line)

func _say(line: Dictionary) -> void:
	var waving: bool = line.get("wave", false)
	_bubble.font_size = line.get("font_size", _default_font_size)
	if line.has("on_start"):
		call(line["on_start"])
	_bubble.placement = BubbleChat.Place.LEFT if is_healthlives_appear else BubbleChat.Place.ABOVE
	_bubble.say(line["text"], _body)
	if line.has("on_revealed"):
		_bubble.line_revealed.connect(call.bind(line["on_revealed"]), CONNECT_ONE_SHOT)
	if waving:
		_wave.start()
	await _bubble.line_dismissed
	if waving:
		_wave.release()
	await _bubble.line_finished
	if waving:
		await _wave.finished

func _show_lives() -> void:
	is_healthlives_appear = true
	await _lives.show_all()

func _lose_one() -> void:
	await _lives.break_heart()
	await get_tree().create_timer(1).timeout
	await _lives.restore_heart()

func get_lives() -> LivesDisplay:
	return _lives

func _start_game() -> void:
	intro_finished.emit()
	var group: GroupData = load(GROUP_PATH)
	GameManager.groups.clear()
	GameManager.groups.append(group)
	GameManager.choose_group(group)
	GameManager.keep_lives_display = true
	SceneManager.go_to(load(GAME_PATH), TransitionConfig.dynamic_fade(0.6))
