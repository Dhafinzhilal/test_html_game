extends Control

const MIN_PREP := 0.8
const LIFE_STEP := 0.25
const ENDING_TIME := 1.3
const WIN_COLOR := Color(0.3, 0.8, 0.35, 0.35)
const LOSE_COLOR := Color(0.9, 0.25, 0.25, 0.35)
const WIN_TINT := Color(0.72, 1.0, 0.72)
const LOSE_TINT := Color(1.0, 0.68, 0.64)
const OBJECTIVE_SOUND: AudioStream = preload("res://source/asset/sfx/pop/pop_02.ogg")
const WIN_SOUND: AudioStream = preload("res://source/asset/sfx/clap/hand_clap_01.ogg")
const LOSE_SOUND: AudioStream = preload("res://source/asset/sfx/squeak/squeak_02.ogg")

@export_file("*.tscn") var group_end_path := ""
@export_file("*.tscn") var game_over_path := ""
@export var win_text := "NICE!"
@export var lose_text := "MISS!"
@export var interlude_fade := 0.2

@onready var _paper: TextureRect = $Paper
@onready var _stage: Control = $Stage
@onready var _round_label: Label = $Hud/RoundLabel
@onready var _speed_label: Label = $Hud/SpeedLabel
@onready var _timer_back: ColorRect = $Hud/TimerBack
@onready var _timer_fill: ColorRect = $Hud/TimerBack/TimerFill
@onready var _flash: ColorRect = $Flash
@onready var _result: ObjectiveBurst = $ResultBurst
@onready var _prep: Control = $Prep
@onready var _interlude: Control = $Prep/Interlude
@onready var _round_title: Label = $Prep/RoundTitle
@onready var _kind_label: Label = $Prep/KindLabel
@onready var _objective: ObjectiveBurst = $Prep/Objective
@onready var _lives: LivesDisplay = _interlude.get_lives()

var _microgame: MicroGameBase
var _default_style := GroupData.new()
var _playing := false
var _lives_busy := false
var _shown_lives := -1
var _pending_lives := -1

func _ready() -> void:
	GameManager.round_ready.connect(_on_round_ready)
	GameManager.lives_changed.connect(_on_lives_changed)
	GameManager.group_cleared.connect(_on_group_cleared)
	GameManager.game_over.connect(_on_game_over)
	_result.hide_burst()
	_objective.hide_burst()
	_kind_label.visible = false
	_round_title.text = ""
	_prep.visible = true
	if GameManager.keep_lives_display:
		GameManager.keep_lives_display = false
		_lives.show_instant()
		_shown_lives = _lives.count
	while not can_process():
		await get_tree().process_frame
	GameManager.start_run()

func _process(_delta: float) -> void:
	if not _playing or _microgame == null:
		return
	_timer_fill.size.x = _timer_back.size.x * _microgame.get_time_ratio()

func _on_round_ready(scene: PackedScene, kind: int, speed: float) -> void:
	var game := scene.instantiate() as MicroGameBase
	await _show_prep(game.instruction, kind, speed)
	_round_label.text = _round_text()
	_speed_label.text = "x%.2f" % speed
	_microgame = game
	_stage.add_child(game)
	game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	game.finished.connect(_on_finished)
	_playing = true
	game.start(speed)

func _on_finished(won: bool) -> void:
	_playing = false
	await _show_result(won)
	_microgame.queue_free()
	_microgame = null
	GameManager.report_result(won)

func _on_lives_changed(lives: int) -> void:
	_pending_lives = lives

func _on_group_cleared(_group: GroupData) -> void:
	await _show_ending("CLEARED!")
	_leave(group_end_path)

func _on_game_over(_mode: int, _wins: int) -> void:
	await _show_ending("GAME OVER")
	_leave(game_over_path)

func _leave(path: String) -> void:
	if not ResourceLoader.exists(path):
		push_warning("GameScreen: target scene not found: %s" % path)
		return
	var style := _group_style()
	var transition := style.transition if style.transition else TransitionConfig.fade(style.prep_color)
	SceneManager.go_to(load(path), transition)

func _show_prep(text: String, kind: int, speed: float) -> void:
	var style := _group_style()
	_tint_paper(style)
	_round_title.text = _round_text()
	_kind_label.text = _kind_title(kind)
	_kind_label.visible = _kind_label.text != ""
	await _fade_prep(true)
	_objective.show_text(text)
	Sfx.play(self, OBJECTIVE_SOUND)
	_sync_lives()
	await get_tree().create_timer(_prep_time(style, kind, speed)).timeout
	while _lives_busy:
		await get_tree().process_frame
	await _fade_prep(false)
	_objective.hide_burst()

func _show_ending(text: String) -> void:
	var style := _group_style()
	_tint_paper(style)
	_round_title.text = ""
	_kind_label.visible = false
	await _fade_prep(true)
	_objective.show_text(text)
	Sfx.play(self, OBJECTIVE_SOUND)
	_sync_lives()
	await get_tree().create_timer(ENDING_TIME).timeout
	while _lives_busy:
		await get_tree().process_frame

func _tint_paper(style: GroupData) -> void:
	var paper := _interlude.get_node_or_null("PaperBG") as CanvasItem
	if paper:
		paper.self_modulate = style.prep_color

func _fade_prep(show: bool) -> void:
	if show == (_prep.visible and _prep.modulate.a >= 1.0):
		return
	if show:
		_prep.modulate.a = 0.0 if not _prep.visible else _prep.modulate.a
		_prep.visible = true
	var tween := create_tween()
	tween.tween_property(_prep, "modulate:a", 1.0 if show else 0.0, interlude_fade)
	await tween.finished
	if not show:
		_prep.visible = false

func _sync_lives() -> void:
	if _lives_busy:
		return
	_lives_busy = true
	if _shown_lives < 0:
		await _lives.show_all()
		_shown_lives = _lives.count
	var target := clampi(_pending_lives, 0, _lives.count) if _pending_lives >= 0 else _shown_lives
	while _shown_lives > target:
		_shown_lives -= 1
		await _lives.break_heart(_shown_lives)
		await get_tree().create_timer(LIFE_STEP).timeout
	while _shown_lives < target:
		await _lives.restore_heart(_shown_lives)
		_shown_lives += 1
		await get_tree().create_timer(LIFE_STEP * 0.5).timeout
	_lives_busy = false

func _show_result(won: bool) -> void:
	var style := _group_style()
	_flash.color = WIN_COLOR if won else LOSE_COLOR
	_flash.modulate.a = 1.0
	_result.show_text(win_text if won else lose_text, WIN_TINT if won else LOSE_TINT)
	Sfx.play(self, WIN_SOUND if won else LOSE_SOUND)
	var tween := create_tween()
	tween.tween_property(_flash, "modulate:a", 0.0, style.result_time)
	await tween.finished
	_result.hide_burst()

func _round_text() -> String:
	if GameManager.round_total > 0:
		return "ROUND %d / %d" % [mini(GameManager.round_number, GameManager.round_total), GameManager.round_total]
	return "ROUND %d" % GameManager.round_number

func _prep_time(style: GroupData, kind: int, speed: float) -> float:
	if kind == GameManager.Kind.BOSS:
		return style.boss_prep_time
	return maxf(style.prep_time / speed, MIN_PREP)

func _kind_title(kind: int) -> String:
	if kind == GameManager.Kind.BOSS:
		return "BOSS"
	if kind == GameManager.Kind.SPECIAL:
		return "SPECIAL"
	return ""

func _group_style() -> GroupData:
	if GameManager.mode == GameManager.Mode.STORY and GameManager.current_group:
		return GameManager.current_group
	return _default_style
