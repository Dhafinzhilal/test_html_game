extends Control

const TUTORIAL_PATH := "res://source/scene/story_group/tutorial/tutorial.tscn"
const GROUP_PATH := "res://source/data/story_group/tutorial/story_settings.tres"
const GAME_PATH := "res://source/scene/game.tscn"
const TEST_PATH := "res://source/scene/menu/microgame_launcher.tscn"

const MUSIC: AudioStream = preload("res://source/asset/music/hamster_haven.ogg")
const MUSIC_VOLUME_DB := 2.0
const SILENT_DB := -50.0
const SLIDE_TIME := 0.35
const HINT_TIME := 0.7
const HINT_FADE := 0.55
const LOGIN_CHECKS := 20
const LOGIN_CHECK_TIME := 0.5
const KEYBOARD_HINT := "PRESS ANYTHING TO START!"
const TOUCH_HINT := "TAP ANYWHERE TO START!"
const FOCUS_ACTIONS: Array[StringName] = [&"ui_focus_next", &"ui_focus_prev", &"ui_left", &"ui_right", &"ui_up", &"ui_down"]

@onready var _home: Control = $Home
@onready var _hint: Label = $Home/Hint
@onready var _title: TitleLettering = $Home/Title
@onready var _settings: Control = $Settings
@onready var _credits: Control = $Credits
@onready var _scores: Control = $Leaderboard

var _music := SongPlayer.new(MUSIC)
var _page: Control
var _tween: Tween
var _heard_input := false
var _leaving := false

func _ready() -> void:
	_music.volume_db = MUSIC_VOLUME_DB
	add_child(_music)
	_music.play_from(0.0)
	$Home/Buttons/Endless.pressed.connect(_play_endless)
	$Home/Settings.pressed.connect(_show_page.bind(_settings))
	$Home/Leaderboard.pressed.connect(_show_page.bind(_scores))
	$Home/Buttons/Credits.pressed.connect(_show_page.bind(_credits))
	$Home/Test.visible = OS.is_debug_build()
	$Home/Test.pressed.connect(_leave.bind(TEST_PATH))
	_settings.closed.connect(_show_page.bind(_home))
	_scores.closed.connect(_show_page.bind(_home))
	_credits.closed.connect(_show_page.bind(_home))
	_page = _home
	_title.song = _music
	_back_icon($Home/Settings)
	_back_icon($Home/Leaderboard)
	_blink_hint()
	$Home/Login.pressed.connect(PlayLoop.login)
	_check_login()

func _check_login() -> void:
	PlayLoop.request_player(false)
	for i in LOGIN_CHECKS:
		await get_tree().create_timer(LOGIN_CHECK_TIME).timeout
		$Home/Login.visible = PlayLoop.is_guest()
		if PlayLoop.is_name_denied():
			Leaderboard.forget_online_names()
			return

func _back_icon(button: Button) -> void:
	var shape := SketchShape.make(SketchShape.Kind.CIRCLE, button.size, SketchStyle.PAPER)
	shape.scribble = false
	shape.scribble_base = 1.0
	shape.outline_color = SketchStyle.INK
	shape.show_behind_parent = true
	shape.position = button.size * 0.5
	button.add_child(shape, false, INTERNAL_MODE_FRONT)
	button.move_child(shape, 0)

func _input(event: InputEvent) -> void:
	if _heard_input or not event.is_pressed():
		return
	_heard_input = true
	if OS.has_feature("web"):
		_music.play_from(0.0)

func _unhandled_input(event: InputEvent) -> void:
	if _page != _home:
		if event.is_action_pressed(&"ui_cancel"):
			_show_page(_home)
	elif FOCUS_ACTIONS.any(func(action: StringName) -> bool: return event.is_action_pressed(action)):
		$Home/Buttons/Endless.grab_focus(true)
	elif _is_start(event):
		_play()

func _is_start(event: InputEvent) -> bool:
	if not event.is_pressed() or event.is_echo() or event.is_action(&"ui_cancel"):
		return false
	if event.is_action(&"ui_accept") and get_viewport().gui_get_focus_owner():
		return false
	if event is InputEventMouseButton:
		return event.button_index == MOUSE_BUTTON_LEFT
	return event is InputEventKey or event is InputEventJoypadButton

func _blink_hint() -> void:
	var mobile := OS.has_feature("web_android") or OS.has_feature("web_ios") or OS.has_feature("mobile")
	_hint.text = TOUCH_HINT if mobile else KEYBOARD_HINT
	var tween := create_tween().set_loops().set_trans(Tween.TRANS_SINE)
	tween.tween_property(_hint, "modulate:a", HINT_FADE, HINT_TIME)
	tween.tween_property(_hint, "modulate:a", 1.0, HINT_TIME)

func _show_page(page: Control) -> void:
	if page == _page or _leaving or (_tween and _tween.is_running()):
		return
	var side := size.x if _page == _home else -size.x
	var old := _page
	_page = page
	page.visible = true
	page.position.x = side
	_tween = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_tween.tween_property(old, "position:x", -side, SLIDE_TIME)
	_tween.tween_property(page, "position:x", 0.0, SLIDE_TIME)
	_tween.chain().tween_callback(old.hide)
	if page == _home:
		get_viewport().gui_release_focus()
	else:
		page.find_next_valid_focus().grab_focus(true)

func _play() -> void:
	GameManager.mode = GameManager.Mode.STORY
	_leave(TUTORIAL_PATH)

func _play_endless() -> void:
	GameManager.groups.assign([load(GROUP_PATH)])
	GameManager.mode = GameManager.Mode.ENDLESS
	_leave(GAME_PATH)

func _leave(path: String) -> void:
	if _leaving:
		return
	_leaving = true
	var transition := TransitionConfig.dynamic_fade()
	create_tween().tween_property(_music, "volume_db", SILENT_DB, transition.duration)
	SceneManager.go_to(load(path), transition)
