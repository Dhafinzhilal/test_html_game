extends MicroGameBase

const RUB: AudioStream = preload("res://source/asset/sfx/paper/rip_01.ogg")
const STEPS := 120
const PIECE_STEPS := 3
const FRAME := Color(0.55, 0.62, 0.7)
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
var _dust: CPUParticles2D
var _tilt := 0.0
var _dust_time := 0.0

func _on_start() -> void:
	_add_stand()
	_board = SketchShape.make(SketchShape.Kind.RECT, board_size, Color(0.99, 0.99, 1.0), board_art)
	_board.position = Vector2(size.x * 0.5, 360.0)
	_board.scribble = false
	_board.outline_color = FRAME
	_board.outline_width = 20.0
	add_child(_board)
	for i in grow_count(first_count, most_count):
		_add_scribble(INK_COLORS[i % INK_COLORS.size()])
	_total = _pieces.size()
	_eraser = SketchShape.make(SketchShape.Kind.RECT, eraser_size, SketchStyle.YELLOW, eraser_art)
	_eraser.position = _board.position + board_size * 0.5 - eraser_size * 0.6
	_add_dust()
	add_child(_eraser)
	if eraser_art == null:
		var felt := SketchShape.make(SketchShape.Kind.RECT, Vector2(eraser_size.x - 14.0, 34.0), SketchStyle.INK)
		felt.outline_color = SketchStyle.INK
		felt.position.y = eraser_size.y * 0.5 - 20.0
		_eraser.add_child(felt)

func _add_stand() -> void:
	var tray := SketchShape.make(SketchShape.Kind.RECT, Vector2(board_size.x * 0.8, 34.0), FRAME)
	tray.outline_color = FRAME.darkened(0.3)
	tray.scribble_base = 1.0
	tray.position = Vector2(size.x * 0.5, 360.0 + board_size.y * 0.5 + 34.0)
	add_child(tray)
	for i in INK_COLORS.size():
		var pen := SketchShape.make(SketchShape.Kind.RECT, Vector2(84.0, 20.0), INK_COLORS[i])
		pen.outline_color = INK_COLORS[i]
		pen.scribble_base = 1.0
		pen.position = Vector2(-board_size.x * 0.3 + i * 110.0, -10.0)
		tray.add_child(pen)

func _add_dust() -> void:
	_dust = CPUParticles2D.new()
	_dust.emitting = false
	_dust.amount = 18
	_dust.lifetime = 0.5
	_dust.local_coords = false
	_dust.emission_shape = CPUParticles2D.EMISSION_SHAPE_SPHERE
	_dust.emission_sphere_radius = 50.0
	_dust.direction = Vector2.DOWN
	_dust.spread = 70.0
	_dust.gravity = Vector2(0.0, 500.0)
	_dust.initial_velocity_min = 40.0
	_dust.initial_velocity_max = 160.0
	_dust.scale_amount_min = 5.0
	_dust.scale_amount_max = 12.0
	_dust.color = Color(SketchStyle.INK, 0.6)
	add_child(_dust)

func _process(delta: float) -> void:
	_tilt = lerpf(_tilt, 0.0, minf(delta * 7.0, 1.0))
	_eraser.rotation = lerpf(_eraser.rotation, _tilt, minf(delta * 18.0, 1.0))
	_dust.position = _eraser.position
	_dust_time -= delta
	_dust.emitting = _dust_time > 0.0

func _shine() -> void:
	var window := Control.new()
	window.clip_contents = true
	window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	window.size = board_size - Vector2.ONE * 24.0
	window.position = _board.position - window.size * 0.5
	add_child(window)
	var tall := window.size.y
	for wide: float in [130.0, 40.0]:
		var ray := Polygon2D.new()
		ray.polygon = PackedVector2Array([Vector2(160.0, 0.0), Vector2(160.0 + wide, 0.0), Vector2(wide, tall), Vector2(0.0, tall)])
		ray.color = Color(0.6, 0.88, 1.0, 0.75)
		ray.position.x = -320.0 if wide > 100.0 else -410.0
		window.add_child(ray)
		ray.create_tween().tween_property(ray, "position:x", ray.position.x + window.size.x + 460.0, 0.6)
	var pop := _board.create_tween()
	pop.tween_property(_board, "scale", Vector2.ONE * 1.03, 0.1)
	pop.tween_property(_board, "scale", Vector2.ONE, 0.15)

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
	var target := PointerInput.position(event)
	_tilt = clampf((target.x - _eraser.position.x) * 0.012, -0.4, 0.4)
	_eraser.position = target
	var before := _pieces.size()
	for piece: Line2D in _pieces.duplicate():
		if PointerInput.swiped(event, (piece.points[1] + piece.points[2]) * 0.5, erase_radius):
			_erase(piece)
	if _pieces.size() < before:
		_dust_time = 0.15
		Sfx.play(self, RUB, randf_range(1.2, 1.5), -14.0)
	if _pieces.size() <= _total * forgive:
		for piece: Line2D in _pieces.duplicate():
			_erase(piece)
		win()
		_shine()

func _erase(piece: Line2D) -> void:
	_pieces.erase(piece)
	var tween := create_tween()
	tween.tween_property(piece, "modulate:a", 0.0, 0.08)
	tween.tween_callback(piece.queue_free)
