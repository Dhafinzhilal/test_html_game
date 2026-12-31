extends MicroGameBase

const RUB: AudioStream = preload("res://source/asset/sfx/paper/rip_01.ogg")
const STEPS := 120
const PIECE_STEPS := 3
const INK_COLORS := [SketchStyle.INK, SketchStyle.RED, SketchStyle.GREEN]

@export var first_count := 1
@export var most_count := 3
@export var board_size := Vector2(940.0, 480.0)
@export var eraser_size := Vector2(170.0, 110.0)
@export var erase_radius := 85.0
@export_range(0.0, 0.3, 0.01) var forgive := 0.05

@export_group("Art")
@export var board_art: Texture2D
@export var eraser_art: Texture2D

var _board: SketchShape
var _eraser: SketchShape
var _pieces: Array[Line2D] = []
var _total := 0

func _on_start() -> void:
	_board = SketchShape.make(SketchShape.Kind.RECT, board_size, SketchStyle.WHITE, board_art)
	_board.position = Vector2(size.x * 0.5, 360.0)
	_board.scribble = false
	add_child(_board)
	for i in grow_count(first_count, most_count):
		_add_scribble(INK_COLORS[i % INK_COLORS.size()])
	_total = _pieces.size()
	_eraser = SketchShape.make(SketchShape.Kind.RECT, eraser_size, SketchStyle.YELLOW, eraser_art)
	_eraser.position = _board.position + board_size * 0.5 - eraser_size * 0.6
	add_child(_eraser)

func _add_scribble(color: Color) -> void:
	var reach := board_size * 0.5 - Vector2(90.0, 70.0)
	var loops := Vector2([2.0, 3.0].pick_random(), [3.0, 4.0, 5.0].pick_random())
	var offset := Vector2(randf(), randf()) * TAU
	var points := PackedVector2Array()
	for i in STEPS + 1:
		var turn := TAU * i / STEPS
		points.append(_board.position + reach * Vector2(sin(turn * loops.x + offset.x), sin(turn * loops.y + offset.y)))
	for i in range(0, STEPS, PIECE_STEPS):
		var piece := SketchStyle.line(color, 16.0)
		piece.points = points.slice(i, i + PIECE_STEPS + 1)
		add_child(piece)
		_pieces.append(piece)

func _input(event: InputEvent) -> void:
	if not PointerInput.is_press(event) and not PointerInput.is_drag(event):
		return
	_eraser.position = PointerInput.position(event)
	var before := _pieces.size()
	for piece: Line2D in _pieces.duplicate():
		if PointerInput.swiped(event, (piece.points[1] + piece.points[2]) * 0.5, erase_radius):
			_erase(piece)
	if _pieces.size() < before:
		Sfx.play(self, RUB, randf_range(1.2, 1.5), -14.0)
	if _pieces.size() <= _total * forgive:
		for piece: Line2D in _pieces.duplicate():
			_erase(piece)
		win()

func _erase(piece: Line2D) -> void:
	_pieces.erase(piece)
	var tween := create_tween()
	tween.tween_property(piece, "modulate:a", 0.0, 0.08)
	tween.tween_callback(piece.queue_free)
