extends Control

const BEAT := 60.0 / 88.0
const CYCLE := BEAT * 2.0
const SCORE_TIME := BEAT * 4.0
const LIFE_STEP := 0.25
const ENDING_TIME := BEAT * 4.0
const JINGLE_BEATS := 4
const SPEED_UP_BEATS := 2
const SLOW_DOWN_BEATS := 1
const PREP_BEATS := 4
const THROW_BEATS := 0.5
const UNFOLD_BEATS := 1.0
const CRUMPLE_BEATS := 1.0
const PAPER_BEATS := THROW_BEATS + UNFOLD_BEATS
const OBJECTIVE_BEATS := 2.5
const LAND_BEATS := 1.0
const BLEND_STEPS := 4
const SPEED_UP_SWAY := &"score_2"
const WIN_COLOR := Color(0.3, 0.8, 0.35, 0.35)
const LOSE_COLOR := Color(0.9, 0.25, 0.25, 0.35)
const WIN_TINT := Color(0.72, 1.0, 0.72)
const LOSE_TINT := Color(1.0, 0.68, 0.64)
const OBJECTIVE_SOUND: AudioStream = preload("res://source/asset/sfx/pop/pop_02.ogg")
const SPEED_UP_SOUND: AudioStream = preload("res://source/asset/sfx/whistle/slide_whistle_up.ogg")
const SPEED_UP_VOLUME_DB := -12.0
const WIN_SOUND: AudioStream = preload("res://source/asset/sfx/clap/hand_clap_01.ogg")
const LOSE_SOUND: AudioStream = preload("res://source/asset/sfx/squeak/squeak_02.ogg")
const MUSIC: AudioStream = preload("res://source/asset/music/wacky_wobblings_cues.ogg")
const MUSIC_VOLUME_DB := -2.0
const CUE_START := {
	&"intro": 0,
	&"scored_main": 26,
	&"missed_main": 36,
	&"missed_main_2": 46,
	&"scored_speed": 60,
	&"missed_speed": 72,
	&"scored_end": 84,
	&"missed_end": 94,
	&"main": 4,
	&"main_3": 12,
	&"main_speed": 14,
	&"main_2": 50,
}
const MAIN_CUES: Array[StringName] = [&"main", &"main_2", &"main_3"]

@export_file("*.tscn") var group_end_path := ""
@export_file("*.tscn") var game_over_path := ""
@export var win_text := "NICE!"
@export var lose_text := "MISS!"
@export var speed_up_text := "SPEED UP!"
@export var boss_text := "BOSS!"

@onready var _sandbox: GameSandbox = $Sandbox
@onready var _stage: Control = $Stage
@onready var _timer_back: ColorRect = $Hud/TimerBack
@onready var _timer_fill: ColorRect = $Hud/TimerBack/TimerFill
@onready var _flash: ColorRect = $Flash
@onready var _result: ObjectiveBurst = $ResultBurst
@onready var _paper: PaperBall = $PaperBall
@onready var _prep: Control = $Prep
@onready var _interlude: Control = $Prep/Interlude
@onready var _notice: ObjectiveBurst = $Prep/Notice
@onready var _objective: ObjectiveBurst = $Objective
@onready var _hint: ControlHint = $Objective/Hint
@onready var _lives: LivesDisplay = _interlude.get_lives()
@onready var _anim: AnimationPlayer = _interlude.get_animation_player()

var _microgame: MicroGameBase
var _default_style := GroupData.new()
var _music := SongPlayer.new(MUSIC)
var _music_tween: Tween
var _cue_time := 0.0
var _cue_start := 0.0
var _won := false
var _swaying := false
var _mood := {}
var _reaction := &""
var _rest := {}
var _sway := &"score_1"
var _blend_rest := {}
var _blend_from := {}
var _blend_start := 0.0
var _main := &"main"
var _speed_up := false
var _playing := false
var _lives_busy := false
var _shown_lives := -1
var _pending_lives := -1
var _played := 0
var _appearances := {}

func _ready() -> void:
	GameManager.round_ready.connect(_on_round_ready)
	GameManager.speed_up.connect(_on_speed_up)
	GameManager.lives_changed.connect(_on_lives_changed)
	GameManager.group_cleared.connect(_on_group_cleared)
	GameManager.game_over.connect(_on_game_over)
	_result.hide_burst()
	_notice.hide_burst()
	_objective.hide_burst()
	_prep.visible = true
	if GameManager.keep_lives_display:
		GameManager.keep_lives_display = false
		_lives.show_instant()
		_shown_lives = _lives.count
		_anim.play("prepare")
		_anim.advance(0.0)
		_anim.pause()
	while not can_process():
		await get_tree().process_frame
	_sandbox.add_child(_music)
	GameManager.run_started.connect(_lives.start_beat.bind(_music, 60.0 / BEAT))
	GameManager.start_run()

func _process(delta: float) -> void:
	_cue_time = _music.get_time() - _cue_start if _music.playing else _cue_time + delta
	if _swaying:
		_update_sway()
	if not _playing or _microgame == null:
		return
	_timer_fill.size.x = _timer_back.size.x * _microgame.get_time_ratio()

func _on_round_ready(scene: PackedScene, kind: int, _next_speed: float) -> void:
	var game := scene.instantiate() as MicroGameBase
	_appearances[scene] = _appearances.get(scene, 0) + 1
	game.appearance = _appearances[scene]
	SongPlayer.prepare(game.music)
	await _close_round(_next_cue())
	await _show_prep(game, kind)
	await _unfold(game)
	_playing = true
	game.start()

func _unfold(game: MicroGameBase) -> void:
	_timer_fill.size.x = _timer_back.size.x
	_microgame = game
	game.process_mode = PROCESS_MODE_DISABLED
	_stage.add_child(game)
	game.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	game.decided.connect(_show_flash)
	game.finished.connect(_on_finished)
	game.open()
	await _paper.throw_in(THROW_BEATS * BEAT)
	await _paper.unfold(UNFOLD_BEATS * BEAT)
	_stop_music(_group_style().fade_transition_music)
	_prep.visible = false
	_paper.hide_paper()
	_swaying = false
	_notice.hide_burst()
	_objective.pop_out()

func _on_finished(won: bool) -> void:
	_playing = false
	_played += 1
	_won = won
	GameManager.report_result(won, _microgame.decided_ratio)

func _next_cue() -> StringName:
	var song_order := _group_style().music_flow == GroupData.MusicFlow.SONG_ORDER
	if song_order and _won:
		return &"main_speed" if _speed_up else _pick_main()
	if _speed_up:
		return _result_cue("speed")
	if song_order:
		_main = [&"main_2", &"main"].pick_random()
		return &"missed_main_2" if _main == &"main_2" else &"main"
	return _result_cue("main")

func _pick_main() -> StringName:
	var options := MAIN_CUES.duplicate()
	options.erase(_main)
	_main = options.pick_random()
	return _main

func _result_cue(next: String) -> StringName:
	return ("scored_" if _won else "missed_") + next

func _close_round(cue: StringName) -> void:
	if _microgame == null:
		return
	_play_cue(cue, _group_style().fade_transition_music)
	_result.show_text(win_text if _won else lose_text, WIN_TINT if _won else LOSE_TINT)
	await get_tree().create_timer(_group_style().result_time).timeout

func _crumple() -> void:
	if _microgame == null:
		return
	_prep.visible = true
	await _paper.crumple(CRUMPLE_BEATS * BEAT)
	_paper.throw_away()
	_result.hide_burst()
	_microgame.queue_free()
	_microgame = null

func _on_speed_up(_speed: float) -> void:
	_speed_up = true

func _on_lives_changed(lives: int) -> void:
	_pending_lives = lives

func _on_group_cleared(_group: GroupData) -> void:
	_finish("CLEARED!", group_end_path)

func _on_game_over(_mode: int, _wins: int) -> void:
	_finish("GAME OVER", game_over_path)

func _finish(text: String, path: String) -> void:
	await _close_round(_result_cue("end"))
	await _show_ending(text)
	_leave(path)

func _leave(path: String) -> void:
	if not ResourceLoader.exists(path):
		push_warning("GameScreen: target scene not found: %s" % path)
		return
	var style := _group_style()
	var transition := style.transition if style.transition else TransitionConfig.fade(style.prep_color)
	SceneManager.go_to(load(path), transition)

func _show_prep(game: MicroGameBase, kind: int) -> void:
	var style := _group_style()
	var beats := JINGLE_BEATS
	_tint_paper(style)
	_interlude.set_score(_played)
	_anim.play("RESET")
	_anim.advance(0.0)
	if _played > 0:
		_prepare_reaction()
	await _crumple()
	if _played == 0:
		await _play_opening()
	else:
		_react()
		_sync_lives()
		await _wait_cue(beats)
	if _speed_up:
		beats += SPEED_UP_BEATS
		var previous := _sway
		_change_sway(_speed_up_sway())
		_show_speed_up()
		await _wait_cue(beats)
		_change_sway(previous)
		_notice.hide_burst()
	_sandbox.speed = GameManager.speed
	if kind == GameManager.Kind.BOSS:
		_notice.show_text(boss_text)
	get_tree().create_timer((PREP_BEATS - OBJECTIVE_BEATS) * BEAT).timeout.connect(_show_objective.bind(game))
	_sync_lives()
	if _played == 0:
		await _play_score()
	else:
		await _wait_cue(beats + PREP_BEATS - PAPER_BEATS)
	while _lives_busy:
		await get_tree().process_frame

func _show_objective(game: MicroGameBase) -> void:
	_hint.present(game.gesture)
	_objective.show_text(game.instruction)
	Sfx.play(self, OBJECTIVE_SOUND)

func _show_speed_up() -> void:
	_speed_up = false
	_notice.show_text(speed_up_text)
	Sfx.play(self, SPEED_UP_SOUND, 1.0, SPEED_UP_VOLUME_DB)
	_sandbox.ramp_to(GameManager.speed, SPEED_UP_BEATS * BEAT)

func _show_ending(text: String) -> void:
	var style := _group_style()
	var time := maxf(ENDING_TIME, style.end_fade_music)
	_tint_paper(style)
	_interlude.set_score(_played)
	_anim.play("RESET")
	_anim.advance(0.0)
	_prepare_reaction()
	await _crumple()
	_react()
	if not _won:
		_mood = _read_mood(_reaction)
	_sync_lives()
	await _wait_cue(JINGLE_BEATS - SLOW_DOWN_BEATS)
	_sandbox.ramp_to(1.0, SLOW_DOWN_BEATS * BEAT)
	await _wait_cue(JINGLE_BEATS)
	_stop_music(style.end_fade_music, time - style.end_fade_music)
	_notice.show_text(text)
	Sfx.play(self, OBJECTIVE_SOUND)
	await get_tree().create_timer(time).timeout
	while _lives_busy:
		await get_tree().process_frame

func _play_opening() -> void:
	_anim.play("prepare")
	_anim.advance(0.0)
	_anim.pause()
	for frame in 2:
		await get_tree().process_frame
	_anim.play("prepare")
	_play_cue("intro", _group_style().start_fade_music)
	await _anim.animation_finished

func _play_score() -> void:
	_anim.play("score_pre")
	_anim.advance(0.0)
	await _anim.animation_finished
	_start_sway()
	await get_tree().create_timer(SCORE_TIME - PAPER_BEATS * BEAT - _anim.get_animation("score_pre").length).timeout

func _pick_sway() -> void:
	var options := _find_animations("score_")
	options.erase(&"score_pre")
	options.erase(_sway)
	if _speed_up and options.size() > 1:
		options.erase(SPEED_UP_SWAY)
	_sway = options.pick_random()

func _speed_up_sway() -> StringName:
	var options := _find_animations("speed_up_")
	return SPEED_UP_SWAY if options.is_empty() else options.pick_random()

func _change_sway(id: StringName) -> void:
	_sway = id
	_blend_sway(_cue_start + roundf(_cue_time / BEAT) * BEAT)

func _blend_sway(start: float) -> void:
	var pose := {}
	for path in _rest:
		pose[path] = _get_value(path)
	_start_sway()
	_blend_rest = _rest
	_blend_start = start
	_update_sway()
	for path in pose:
		if (pose[path] is Vector2 or pose[path] is float) and not is_same(pose[path], _get_value(path)):
			_blend_from[path] = pose[path]
	_update_sway()

func _find_animations(prefix: String) -> Array[StringName]:
	var found: Array[StringName] = []
	for id in _anim.get_animation_list():
		if id.begins_with(prefix):
			found.append(id)
	return found

func _start_sway() -> void:
	_blend_rest = {}
	_blend_from = {}
	_anim.play(_sway)
	_anim.pause()
	_swaying = true

func _update_sway() -> void:
	for path in _blend_rest:
		_set_value(path, _blend_rest[path])
	var time := _music.get_heard_time()
	_anim.seek(fposmod(time - BEAT, CYCLE), true)
	for path in _mood:
		_set_value(path, _mood[path])
	var step := floorf((time - _blend_start) / BEAT * BLEND_STEPS) + 1.0
	if step > BLEND_STEPS:
		_blend_rest = {}
		_blend_from = {}
	for path in _blend_from:
		_set_value(path, lerp(_blend_from[path], _get_value(path), step / (BLEND_STEPS + 1.0)))

func _prepare_reaction() -> void:
	_pick_sway()
	_start_sway()
	_update_sway()
	_rest = _read_rest()
	_reaction = &""
	var options := _find_animations("scored_" if _won else "missed_")
	if not options.is_empty():
		_reaction = options.pick_random()
		_mood = _read_mood(_reaction)
	_lives.react(_won)
	if not _won:
		_darken_background()

func _react() -> void:
	_mood = {}
	if _reaction == &"":
		return
	var id := _reaction
	var length := _anim.get_animation(id).length
	var start := _cue_start + roundf(_cue_time / BEAT) * BEAT
	_swaying = false
	if _won:
		get_tree().create_timer(LAND_BEATS * BEAT).timeout.connect(_interlude.celebrate)
	_anim.play(id)
	_anim.seek(maxf(_music.get_heard_time() - start, 0.0), true)
	while _music.playing and _music.get_heard_time() < start + length:
		await get_tree().process_frame
		if _anim.assigned_animation != id or not _prep.visible:
			return
	_anim.play(id)
	_anim.seek(length, true)
	_blend_sway(start + length)

func _read_mood(id: StringName) -> Dictionary:
	var mood := {}
	var animation := _anim.get_animation(id)
	for track in animation.get_track_count():
		var path := animation.track_get_path(track)
		if path.get_concatenated_subnames() == &"part":
			mood[path] = animation.track_get_key_value(track, 0)
	return mood

func _read_rest() -> Dictionary:
	var rest := {}
	for prefix in ["score_", "scored_", "missed_", "speed_up_"]:
		for id in _find_animations(prefix):
			rest.merge(_read_pose(id))
	return rest

func _read_pose(id: StringName) -> Dictionary:
	var pose := {}
	var animation := _anim.get_animation(id)
	for track in animation.get_track_count():
		if animation.track_get_type(track) in [Animation.TYPE_VALUE, Animation.TYPE_BEZIER]:
			var path := animation.track_get_path(track)
			pose[path] = _get_value(path)
	return pose

func _get_value(path: NodePath) -> Variant:
	return _animated_node(path).get_indexed(NodePath(path.get_concatenated_subnames()))

func _set_value(path: NodePath, value: Variant) -> void:
	_animated_node(path).set_indexed(NodePath(path.get_concatenated_subnames()), value)

func _animated_node(path: NodePath) -> Node:
	return _anim.get_node(_anim.root_node).get_node(NodePath(path.get_concatenated_names()))

func _play_cue(id: StringName, fade: float) -> void:
	_cue_time = 0.0
	_cue_start = CUE_START[id] * BEAT
	_music.volume_linear = 0.0
	_music.play_from(_cue_start)
	_fade_music(db_to_linear(MUSIC_VOLUME_DB), fade)

func _wait_cue(beats: float) -> void:
	while _cue_time < beats * BEAT:
		await get_tree().process_frame

func _stop_music(fade: float, delay := 0.0) -> void:
	_fade_music(0.0, fade, delay)
	_music_tween.tween_callback(_music.stop)

func _fade_music(volume: float, time: float, delay := 0.0) -> void:
	if _music_tween:
		_music_tween.kill()
	if time <= 0.0 and delay <= 0.0:
		_music.volume_linear = volume
	_music_tween = create_tween()
	_music_tween.tween_property(_music, "volume_linear", volume, maxf(time, 0.0)).set_delay(delay)

func _tint_paper(style: GroupData) -> void:
	var paper := _interlude.get_node_or_null("BGPaper") as CanvasItem
	if paper:
		paper.self_modulate = style.prep_color

func _darken_background() -> void:
	var background := _interlude.get_node_or_null("BGMissed") as CanvasItem
	if background == null:
		return
	background.visible = true
	background.modulate.a = 1.0
	var tween := create_tween()
	tween.tween_property(background, "modulate:a", 0.0, BEAT).set_delay(CYCLE + CRUMPLE_BEATS * BEAT)
	tween.tween_callback(background.hide)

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

func _show_flash(won: bool) -> void:
	_flash.color = WIN_COLOR if won else LOSE_COLOR
	_flash.modulate.a = 1.0
	Sfx.play(self, WIN_SOUND if won else LOSE_SOUND)
	create_tween().tween_property(_flash, "modulate:a", 0.0, _group_style().result_time)

func _group_style() -> GroupData:
	if GameManager.mode == GameManager.Mode.STORY and GameManager.current_group:
		return GameManager.current_group
	if not GameManager.groups.is_empty():
		return GameManager.groups[0]
	return _default_style
