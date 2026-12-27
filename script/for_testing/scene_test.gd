extends Control

signal intro_finished

@export var interlude_mode := false

const GAME_PATH := "res://source/scene/game.tscn"
const GROUP_PATH := "res://source/data/for_testing/test_group.tres"

const MUSIC: AudioStream = preload("res://source/asset/music/hamster_haven.ogg")
const MUSIC_VOLUME_DB := -10.0
const MUSIC_FADE := 0.6

const GESTURES := {
	&"hello": Vector2(0.625, 2.125),
	&"talk_1": Vector2(0.0, 1.0),
	&"talk_2": Vector2(0.0, 1.0),
	&"talk_3": Vector2(1.0, 2.0),
	&"talk_4": Vector2(0.625, 2.125),
	&"talk_5": Vector2(0.5, 2.0),
	&"talk_6": Vector2(1.0, 2.0),
	&"talk_7": Vector2(1.0, 2.0),
}

const INTRO: Array[Dictionary] = [
	{"text": "Hello!", "anim": &"hello", "font_size": 80},
	{"text": "Well... I'll explain this quickly.", "anim": &"talk_1"},
	{"text": "This is a fast-paced game about completing microgames.", "anim": &"talk_2"},
	{"text": "The game picks a random microgame, based on the story's theme.", "anim": &"talk_3", "hands_stay": true},
	{"text": "Follow the objective and finish it before time runs out.", "anim": &"talk_4", "hands_stay": true},
	{"text": "You have 4 lives.", "anim": &"talk_5", "hands_stay": true, "on_start": &"_show_lives"},
	{"text": "Every time you fail, you lose one.", "anim": &"talk_6", "on_revealed": &"_lose_one"},
	{"text": "Don't worry, this isn't a hard game.", "anim": &"talk_2"},
	{"text": "Just follow the objective and you'll be fine.", "anim": &"talk_7", "hands_stay": true},
	{"text": "Alright, let's get started!", "anim": &"hello"},
]

@onready var _anim: AnimationPlayer = $Stage/AnimationPlayer
@onready var _audio: AudioStreamPlayer = $Stage/AudioStreamPlayer
@onready var _bubble: BubbleChat = $BubbleChat
@onready var _body: Node2D = $Stage/Rig/Body
@onready var _lives: LivesDisplay = $Lives

var _talk := TalkGesture.new()
var _music := AudioStreamPlayer.new()
var _default_font_size := 0
var is_healthlives_appear := false

func _ready() -> void:
	ScreenFit.pin($Stage, ScreenFit.BOTTOM_CENTER)
	ScreenFit.pin(_lives, ScreenFit.TOP_CENTER)
	if interlude_mode:
		_bubble.visible = false
		return
	_talk.player = _anim
	add_child(_talk)
	_music.stream = MUSIC
	_music.volume_db = MUSIC_VOLUME_DB
	add_child(_music)
	_default_font_size = _bubble.font_size
	await _appear()
	_music.play()
	await _run_intro()
	_start_game()

func _appear() -> void:
	_audio.play(0.0)
	_anim.play("appear")
	_anim.advance(0.0)
	await _anim.animation_finished

func _run_intro() -> void:
	for line in INTRO:
		await _say(line)

func _say(line: Dictionary) -> void:
	_talk.talk(line["anim"], GESTURES[line["anim"]])
	_bubble.font_size = line.get("font_size", _default_font_size)
	if line.has("on_start"):
		call(line["on_start"])
	_bubble.placement = BubbleChat.Place.LEFT if is_healthlives_appear else BubbleChat.Place.ABOVE
	if line.has("on_revealed"):
		_bubble.line_revealed.connect(call.bind(line["on_revealed"]), CONNECT_ONE_SHOT)
	_bubble.say(line["text"], _body)
	await _bubble.line_dismissed
	if not line.get("hands_stay", false):
		_talk.leave()
	await _bubble.line_finished
	if _talk.is_leaving():
		await _talk.settled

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
	create_tween().tween_property(_music, "volume_db", -50.0, MUSIC_FADE)
	SceneManager.go_to(load(GAME_PATH), TransitionConfig.dynamic_fade(MUSIC_FADE))
