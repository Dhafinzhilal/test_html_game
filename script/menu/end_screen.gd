extends Control

const GAME_PATH := "res://source/scene/game.tscn"
const MENU_PATH := "res://source/scene/menu/main_menu.tscn"
const MUSIC: AudioStream = preload("res://source/asset/music/hamster_haven.ogg")
const MUSIC_BEAT := 60.0 / 90.0
const CLIP_BEATS := 2.0
const CLOSE_UP := 1.0
const CLOSE_UP_OFFSET := Vector2(-22.0, 34.0)
const CUTSCENE_BEATS := 5.0
const CAT_OFFSET := Vector2(-345.0, 0.0)
const SLIDE_TIME := 0.5
const POP_TIME := 0.3
const NAME_CHECK_TIME := 0.5

@export var title := "CLEARED!"
@export var title_color := SketchStyle.GREEN
@export var animation := &"hello"
@export var loop_section := Vector2.ZERO
@export var opening_sound: AudioStream
@export var music_volume_db := 0.0
@export var confetti := true
@export var continue_endless := false

@onready var _cat: Control = $Cat
@onready var _burst: ObjectiveBurst = $TitleBurst
@onready var _panel: Control = $Panel
@onready var _score: Label = $Panel/Score
@onready var _board: ScoreBoard = $Panel/Board
@onready var _entry: NameEntry = $Panel/NameEntry
@onready var _rain: CPUParticles2D = get_node_or_null("Rain")

var _music := SongPlayer.new(MUSIC)
var _anim: AnimationPlayer
var _leaving := false

func _ready() -> void:
	_panel.visible = false
	PlayLoop.request_player(true)
	_burst.hide_burst()
	_score.text = "SCORE %d" % GameManager.score
	$Panel/Buttons/Retry.pressed.connect(_retry)
	$Panel/Buttons/Menu.pressed.connect(_menu)
	_entry.entered.connect(_save)
	_anim = _cat.get_animation_player()
	_anim.play("RESET")
	_anim.advance(0.0)
	_anim.play(animation)
	_anim.advance(0.0)
	_anim.pause()
	_cat.place_rig(CLOSE_UP, CLOSE_UP_OFFSET)
	_music.volume_db = music_volume_db
	add_child(_music)
	while not can_process():
		await get_tree().process_frame
	_play_cutscene()

func _process(_delta: float) -> void:
	if _music.playing:
		_anim.seek(_pose_time(_music.get_heard_time() / MUSIC_BEAT), true)

func _pose_time(beat: float) -> float:
	var loop_end := loop_section.y if loop_section.y > 0.0 else _anim.get_animation(animation).length
	if loop_section.x > 0.0:
		if beat < 1.0:
			return beat * loop_section.x
		beat -= 1.0
	return lerpf(loop_section.x, loop_end, fposmod(beat, CLIP_BEATS) / CLIP_BEATS)

func _play_cutscene() -> void:
	_music.play_from(0.0)
	Leaderboard.submit_online(GameManager.score)
	Sfx.play(self, opening_sound)
	if confetti:
		_cat.celebrate()
	if _rain:
		_rain.emitting = true
	_burst.show_text(title, title_color.lightened(0.55))
	await get_tree().create_timer(CUTSCENE_BEATS * MUSIC_BEAT).timeout
	_cat.place_rig(1.0, CAT_OFFSET, SLIDE_TIME)
	_burst.pop_out()
	await get_tree().create_timer(SLIDE_TIME).timeout
	_show_panel()

func _show_panel() -> void:
	var ranked := Leaderboard.find_rank(GameManager.mode, GameManager.score) >= 0
	$Panel/Heading.text = "NEW HIGH SCORE!" if ranked else title
	$Panel/Heading.add_theme_color_override("font_color", SketchStyle.RED if ranked else title_color)
	_entry.visible = ranked
	_board.visible = not ranked
	$Panel/Buttons.visible = not ranked
	_board.show_scores(GameManager.mode)
	$Panel/Login.visible = PlayLoop.is_guest()
	_panel.visible = true
	_panel.modulate.a = 0.0
	create_tween().tween_property(_panel, "modulate:a", 1.0, POP_TIME)
	_use_online_name()

func _use_online_name() -> void:
	while _entry.visible:
		var player := PlayLoop.get_player_name()
		if player != "":
			_save(player, true)
			return
		await get_tree().create_timer(NAME_CHECK_TIME).timeout

func _save(player: String, online := false) -> void:
	if _board.visible:
		return
	var rank := Leaderboard.add(GameManager.mode, player, GameManager.score, online)
	_entry.visible = false
	_board.show_scores(GameManager.mode, rank)
	_board.visible = true
	$Panel/Buttons.visible = true

func _retry() -> void:
	if continue_endless:
		GameManager.continue_endless()
	elif GameManager.mode == GameManager.Mode.STORY:
		GameManager.choose_group(GameManager.current_group)
	_leave(GAME_PATH)

func _menu() -> void:
	_leave(MENU_PATH)

func _leave(path: String) -> void:
	if _leaving:
		return
	_leaving = true
	SceneManager.go_to(load(path), TransitionConfig.dynamic_fade(0.5))
