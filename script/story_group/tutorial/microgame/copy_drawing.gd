extends MicroGameBase

const START: AudioStream = preload("res://source/asset/sfx/click/click_02.ogg")
const WIPE: AudioStream = preload("res://source/asset/sfx/paper/paper_crunch_01.ogg")
const STEP := 8.0

@export var model_scale := 1.1
@export var paper_size := Vector2(560.0, 500.0)
@export_range(0.03, 0.15, 0.005) var max_error := 0.075
@export var wipe_ratio := 0.85

@export_group("Art")
@export var paper_art: Texture2D
@export var pencil_art: Texture2D

@onready var _shapes: Node2D = $Shapes

var _paper: SketchShape
var _pencil: SketchShape
var _strokes: Array[Line2D] = []
var _model := PackedVector2Array()
var _drawn := PackedVector2Array()
var _drawing := false

func _on_start() -> void:
	var sheet := _add_paper(Vector2(size.x * 0.5 - 330.0, 360.0), Vector2(400.0, 420.0))
	_paper = _add_paper(Vector2(size.x * 0.5 + 220.0, 360.0), paper_size)
	var shape: Path2D = _shapes.get_children().pick_random()
	_shapes.hide()
	var points := shape.curve.tessellate_even_length(5, STEP)
	_model = _normalize(points)
	var line := SketchStyle.line(SketchStyle.INK, 16.0)
	line.position = sheet.position
	for point in points:
		line.add_point(point * model_scale)
	add_child(line)
	_pencil = SketchShape.make(SketchShape.Kind.RECT, Vector2(34.0, 150.0), SketchStyle.YELLOW, pencil_art)
	_pencil.rotation = 0.5
	add_child(_pencil)
	_move_pencil(_paper.position)

func _add_paper(center: Vector2, box: Vector2) -> SketchShape:
	var paper := SketchShape.make(SketchShape.Kind.RECT, box, SketchStyle.WHITE, paper_art)
	paper.position = center
	paper.scribble = false
	add_child(paper)
	return paper

func _input(event: InputEvent) -> void:
	if PointerInput.is_press(event) and _paper.contains_global(PointerInput.position(event)):
		_begin_stroke(PointerInput.position(event))
	elif PointerInput.is_drag(event) and _drawing:
		_extend_stroke(PointerInput.position(event))
	elif PointerInput.is_release(event) and _drawing:
		_drawing = false
		_check()

func _begin_stroke(point: Vector2) -> void:
	Sfx.play(self, START)
	_drawing = true
	var line := SketchStyle.line(SketchStyle.TEXT, 18.0)
	add_child(line)
	_strokes.append(line)
	_pencil.move_to_front()
	_add_ink(point)

func _extend_stroke(point: Vector2) -> void:
	var half := paper_size * 0.5
	point = point.clamp(_paper.position - half, _paper.position + half)
	var last := _drawn[-1]
	for i in int(last.distance_to(point) / STEP):
		_add_ink(_drawn[-1].move_toward(point, STEP))

func _add_ink(point: Vector2) -> void:
	_drawn.append(point)
	_strokes[-1].add_point(point)
	_move_pencil(point)

func _move_pencil(point: Vector2) -> void:
	_pencil.position = point - Vector2(0.0, 80.0).rotated(_pencil.rotation)

func _check() -> void:
	var drawn := _normalize(_drawn)
	if maxf(_error(_model, drawn), _error(drawn, _model)) <= max_error:
		win()
	elif _length(drawn) > _length(_model) * wipe_ratio:
		_wipe()

func _wipe() -> void:
	Sfx.play(self, WIPE, 1.4, -8.0)
	_drawn.clear()
	for line in _strokes:
		var tween := create_tween()
		tween.tween_property(line, "modulate:a", 0.0, 0.2)
		tween.tween_callback(line.queue_free)
	_strokes.clear()

static func _normalize(points: PackedVector2Array) -> PackedVector2Array:
	var box := Rect2(points[0], Vector2.ZERO)
	for point in points:
		box = box.expand(point)
	var longest := maxf(box.size.x, box.size.y)
	var scale_box := box.size.maxf(maxf(longest * 0.4, 1.0))
	var result := PackedVector2Array()
	for point in points:
		result.append((point - box.get_center()) / scale_box)
	return result

static func _error(points: PackedVector2Array, others: PackedVector2Array) -> float:
	var total := 0.0
	for point in points:
		var nearest := INF
		for other in others:
			nearest = minf(nearest, point.distance_to(other))
		total += nearest
	return total / points.size()

static func _length(points: PackedVector2Array) -> float:
	var total := 0.0
	for i in range(1, points.size()):
		total += points[i - 1].distance_to(points[i])
	return total
