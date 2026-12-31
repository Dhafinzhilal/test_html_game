extends Control

signal intro_finished

enum SoundAt { START, REVEALED, END }

@export var interlude_mode := false

@export_group("Rig Tween")
@export var rig_tween_duration := 0.5
@export_range(-1, 60, 1) var rig_tween_fps := 8
@export var rig_tween_trans: Tween.TransitionType = Tween.TRANS_QUAD
@export var rig_tween_ease: Tween.EaseType = Tween.EASE_IN_OUT

const GAME_PATH := "res://source/scene/game.tscn"
const GROUP_PATH := "res://source/data/story_group/tutorial/story_settings.tres"

const MUSIC: AudioStream = preload("res://source/asset/music/hamster_haven.ogg")
const PARTY_BLOWER: AudioStream = preload("res://source/asset/sfx/party/party_blower.ogg")
const MUSIC_BPM := 90.0
const MUSIC_VOLUME_DB := 2.0
const MUSIC_FADE := 0.6
const HANDOFF_TIME := 0.375
const RIG_PIVOT := Vector2(662.0, 720.0)

const GESTURES := {
	&"hello": Vector2(0.625, 2.125),
	&"talk_1": Vector2(0.0, 1.0),
	&"talk_2": Vector2(0.0, 1.0),
	&"talk_3": Vector2(1.0, 2.0),
	&"talk_4": Vector2(0.625, 2.125),
	&"talk_5": Vector2(0.5, 2.0),
	&"talk_6": Vector2(1.0, 2.0),
	&"talk_7": Vector2(1.0, 2.0),
	&"prepare": Vector2(0.0, 0.125),
}

const INTRO: Array[Dictionary] = [
	{"text": "Hello!", "anim": &"hello", "font_size": 80, "confetti": true, "sound_effect": {"sound": PARTY_BLOWER, "at": SoundAt.START}, "size_rig": Vector2(2.1, 2.1), "position_rig": Vector2(0, 0)},
	{"text": "Well... I'll explain this quickly.", "anim": &"talk_1", "art": [&"Question"], "size_rig": Vector2(2.1, 2.1), "position_rig": Vector2(0, 0)},
	{"text": "This is a game about completing microgames.", "anim": &"talk_2", "art": [&"Runner", &"Flag"], "size_rig": Vector2(2.1, 2.1), "position_rig": Vector2(0, 0)},
	{"text": "The game picks a random microgame.", "anim": &"talk_3", "hands_stay": true, "art": [&"Dice", &"Cycle"], "size_rig": Vector2(2.1, 2.1), "position_rig": Vector2(0, 0)},
	{"text": "Follow the objective before time runs out.", "anim": &"talk_4", "hands_stay": true, "art": [&"Clock"], "size_rig": Vector2(2.1, 2.1), "position_rig": Vector2(0, 0)},
	{"text": "You have 4 lives.", "anim": &"talk_5", "hands_stay": true, "on_start": &"_show_lives", "size_rig": Vector2(2.1, 2.1), "position_rig": Vector2(0, 0)},
	{"text": "Every time you fail, you lose one.", "anim": &"talk_6", "on_revealed": &"_lose_one", "size_rig": Vector2(2.1, 2.1), "position_rig": Vector2(0, 0)},
	{"text": "Don't worry, this isn't hard.", "anim": &"talk_2", "art": [&"Gamepad"], "size_rig": Vector2(2.1, 2.1), "position_rig": Vector2(0, 0)},
	{"text": "As long as you follow the objective.", "anim": &"talk_7", "hands_stay": true, "size_rig": Vector2(2.1, 2.1), "position_rig": Vector2(0, 0)},
	{"text": "Alright, let's get started!", "anim": &"hello", "hands_stay": true, "bubble": BubbleChat.Place.ABOVE, "size_rig": Vector2(2.1, 2.1), "position_rig": Vector2(0, 0)},
]

@onready var _stage: Node2D = $Stage
@onready var _rig: Node2D = $Stage/Rig
@onready var _anim: AnimationPlayer = $Stage/AnimationPlayer
@onready var _audio: AudioStreamPlayer = $Stage/AudioStreamPlayer
@onready var _bubble: BubbleChat = $BubbleChat
@onready var _body: Node2D = $Stage/Rig/Body
@onready var _lives: LivesDisplay = $Lives
@onready var _illustration: IllustrationDisplay = $Illustration
@onready var _score: Label = $Stage/Rig/HandRight/Sign/Score
@onready var _confetti: CPUParticles2D = $CPUConfetti

var _talk := TalkGesture.new()
var _music := SongPlayer.new(MUSIC)
var _default_font_size := 0
var is_healthlives_appear := false
var _base_size := Vector2.ONE
var _stage_home := Vector2.ZERO
var _rig_size := Vector2.ONE
var _rig_position := Vector2.ZERO
var _rig_tween: Tween

func _ready() -> void:
	_base_size = _rig.scale
	_stage_home = _stage.position
	_rig_size = _base_size
	get_viewport().size_changed.connect(_place_rig)
	_place_rig()
	ScreenFit.pin(_lives, ScreenFit.TOP_CENTER)
	ScreenFit.pin(_illustration, ScreenFit.BOTTOM_CENTER)
	ScreenFit.pin(_confetti, ScreenFit.BOTTOM_CENTER)
	if interlude_mode:
		_bubble.visible = false
		return
	_talk.player = _anim
	add_child(_talk)
	_music.volume_db = MUSIC_VOLUME_DB
	add_child(_music)
	_illustration.follow(_music, MUSIC_BPM)
	_default_font_size = _bubble.font_size
	await _appear()
	_music.play_from(0.0)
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
	_illustration.present(line.get("art", []))
	if line.has("confetti"):
		_confetti.restart()
	if line.has("on_start"):
		call(line["on_start"])
	_bubble.placement = line.get("bubble", BubbleChat.Place.RIGHT if is_healthlives_appear else BubbleChat.Place.ABOVE)
	if line.has("on_revealed"):
		_bubble.line_revealed.connect(call.bind(line["on_revealed"]), CONNECT_ONE_SHOT)
	if _sound_at(line, SoundAt.REVEALED):
		_bubble.line_revealed.connect(_play_sound.bind(line), CONNECT_ONE_SHOT)
	_say_and_move(line)
	if _sound_at(line, SoundAt.START):
		_play_sound(line)
	await _bubble.line_dismissed
	if _sound_at(line, SoundAt.END):
		_play_sound(line)
	_illustration.dismiss()
	if not line.get("hands_stay", false):
		_talk.leave()
	await _bubble.line_finished
	if _talk.is_leaving():
		await _talk.settled

func _say_and_move(line: Dictionary) -> void:
	var size: Vector2 = line.get("size_rig", _base_size)
	var offset: Vector2 = line.get("position_rig", Vector2.ZERO)
	var from_size := _rig_size
	var from_position := _rig_position
	_move_rig(size, offset, 0.0)
	_bubble.say(line["text"], _body)
	_move_rig(from_size, from_position, 0.0)
	_move_rig(size, offset, line.get("tween_rig", rig_tween_duration))

func _sound_at(line: Dictionary, at: SoundAt) -> bool:
	return line.has("sound_effect") and line["sound_effect"].get("at", SoundAt.START) == at

func _play_sound(line: Dictionary) -> void:
	Sfx.play(self, line["sound_effect"]["sound"])

func _move_rig(size: Vector2, offset: Vector2, duration: float) -> void:
	if _rig_tween:
		_rig_tween.kill()
	if duration <= 0.0:
		_rig_size = size
		_rig_position = offset
		_place_rig()
		return
	var from_size := _rig_size
	var from_position := _rig_position
	var steps := maxi(roundi(duration * rig_tween_fps), 1)
	var update := func(progress: float) -> void:
		if rig_tween_fps > 0:
			progress = floorf(progress * steps) / steps
		var weight: float = Tween.interpolate_value(0.0, 1.0, progress, 1.0, rig_tween_trans, rig_tween_ease)
		_rig_size = from_size.lerp(size, weight)
		_rig_position = from_position.lerp(offset, weight)
		_place_rig()
	_rig_tween = create_tween()
	_rig_tween.tween_method(update, 0.0, 1.0, duration)

func _place_rig() -> void:
	var factor := _rig_size / _base_size
	var screen_offset := (get_viewport_rect().size - ScreenFit.DESIGN_SIZE) * ScreenFit.BOTTOM_CENTER
	_stage.scale = factor
	_stage.position = _stage_home + _rig_position + RIG_PIVOT * (Vector2.ONE - factor) + screen_offset

func _show_lives() -> void:
	is_healthlives_appear = true
	await _lives.show_all()

func _lose_one() -> void:
	await _lives.break_heart()
	await get_tree().create_timer(1).timeout
	await _lives.restore_heart()

func get_lives() -> LivesDisplay:
	return _lives

func get_animation_player() -> AnimationPlayer:
	return _anim

func celebrate() -> void:
	_confetti.restart()

func place_rig(zoom: float, offset: Vector2, duration := 0.0) -> void:
	_move_rig(_base_size * zoom, offset, duration)

func set_score(value: int) -> void:
	_score.text = str(value)

func _start_game() -> void:
	intro_finished.emit()
	var group: GroupData = load(GROUP_PATH)
	GameManager.groups.clear()
	GameManager.groups.append(group)
	GameManager.choose_group(group)
	GameManager.keep_lives_display = true
	_talk.talk(&"prepare", GESTURES[&"prepare"])
	_move_rig(_base_size, Vector2.ZERO, HANDOFF_TIME - 0.125)
	create_tween().tween_property(_music, "volume_db", -50.0, HANDOFF_TIME)
	await get_tree().create_timer(HANDOFF_TIME).timeout
	SceneManager.go_to(load(GAME_PATH), TransitionConfig.instant())
