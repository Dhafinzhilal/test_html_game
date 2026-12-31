class_name MicroGameBase
extends Control

signal decided(won: bool)
signal finished(won: bool)

enum AfterResult { WAIT, SKIP }
enum Gesture { TAP, DRAG, SWIPE, RUB, SHAKE }

@export var instruction := ""
@export var gesture := Gesture.TAP
@export var duration := 4.0
@export var win_on_timeout := false
@export var grow_step := 1

@export_group("Music")
@export var music: AudioStream
@export var music_volume_db := -3.0

@export_group("After Result")
@export var after_win := AfterResult.WAIT
@export var after_lose := AfterResult.WAIT
@export var skip_time_left := 0.5

@export_group("Art")
@export var background: Texture2D
@export var background_color := Color.TRANSPARENT
@export var frame_art: Texture2D

var appearance := 1
var decided_ratio := 0.0

var _music: SongPlayer
var _timer: Timer
var _opened := false
var _done := false
var _won := false

func _ready() -> void:
	if get_tree().current_scene == self:
		RenderingServer.set_default_clear_color(SketchStyle.PAPER)
		finished.connect(func(_result: bool) -> void: get_tree().reload_current_scene())
		start()

func open() -> void:
	_opened = true
	_add_background()
	_on_start()
	_add_frame_art()

func start() -> void:
	if not _opened:
		open()
	process_mode = PROCESS_MODE_INHERIT
	_timer = Timer.new()
	_timer.one_shot = true
	add_child(_timer)
	_timer.timeout.connect(_on_timeout)
	_timer.start(duration)
	_play_music()

func win() -> void:
	_decide(true)

func lose() -> void:
	_decide(false)

func get_time_left() -> float:
	return _timer.time_left if _timer else duration

func get_time_ratio() -> float:
	if _timer == null:
		return 1.0
	return clampf(_timer.time_left / duration, 0.0, 1.0)

func is_done() -> bool:
	return _done

func grow_count(first: int, most: int) -> int:
	return mini(first + (appearance - 1) * grow_step, most)

func pick_art(arts: Array[Texture2D], index: int) -> Texture2D:
	return arts[index] if index < arts.size() else null

func _add_background() -> void:
	var node: Control
	if background:
		var picture := TextureRect.new()
		picture.texture = background
		picture.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		node = picture
	else:
		var fill := ColorRect.new()
		fill.color = background_color
		node = fill
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(node)

func _add_frame_art() -> void:
	if frame_art == null:
		return
	var frame := TextureRect.new()
	frame.texture = frame_art
	frame.material = SketchStyle.SPRITE_MATERIAL
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.z_index = 10
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(frame)

func _play_music() -> void:
	if music == null:
		return
	_music = SongPlayer.new(music)
	_music.volume_db = music_volume_db
	_music.pitch_scale = Engine.time_scale
	add_child(_music)
	_music.play_from(0.0)

func _decide(won: bool) -> void:
	if _done:
		return
	_done = true
	_won = won
	decided_ratio = get_time_ratio()
	set_process_input(false)
	decided.emit(won)
	var after := after_win if won else after_lose
	if after == AfterResult.SKIP and _timer.time_left > skip_time_left:
		_timer.start(maxf(skip_time_left, 0.01))

func _on_timeout() -> void:
	_decide(win_on_timeout)
	if _music:
		_music.stop()
	process_mode = Node.PROCESS_MODE_DISABLED
	finished.emit(_won)

func _on_start() -> void:
	pass
