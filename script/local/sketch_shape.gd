@tool
class_name SketchShape
extends Node2D

enum Kind { CIRCLE, RECT, STAR }

const CIRCLE_STEPS := 36
const CORNER_STEPS := 6
const CORNER_RADIUS := 26.0

const SHOW_IF := {
	"kind": {
		"radius": [Kind.CIRCLE, Kind.STAR],
		"half_size": [Kind.RECT],
	},
	"scribble": {
		"scribble_base": [true],
	},
}

@export var kind := Kind.CIRCLE:
	set(value):
		kind = value
		_rebuild()
@export var radius := 60.0:
	set(value):
		radius = value
		_rebuild()
@export var half_size := Vector2(100.0, 70.0):
	set(value):
		half_size = value
		_rebuild()
@export var fill_color := SketchStyle.YELLOW:
	set(value):
		fill_color = value
		_rebuild()
@export var outline_color := SketchStyle.OUTLINE:
	set(value):
		outline_color = value
		_rebuild()
@export var outline_width := 16.0:
	set(value):
		outline_width = value
		_rebuild()
@export_range(0.0, 0.12, 0.005) var wobble := 0.04:
	set(value):
		wobble = value
		_rebuild()

@export var scribble := true:
	set(value):
		scribble = value
		_rebuild()
@export_range(0.0, 1.0, 0.01) var scribble_base := 0.45:
	set(value):
		scribble_base = value
		_rebuild()

var _fill: Polygon2D
var _scribble: ScribbleFill
var _line: Line2D

func _validate_property(property: Dictionary) -> void:
	InspectorFilter.apply(self, property, SHOW_IF)

func _ready() -> void:
	if Engine.is_editor_hint():
		return
	_fill = Polygon2D.new()
	_fill.material = SketchStyle.MATERIAL
	add_child(_fill)
	_scribble = ScribbleFill.new()
	_scribble.material = SketchStyle.MATERIAL
	add_child(_scribble)
	_line = Line2D.new()
	_line.material = SketchStyle.INK_MATERIAL
	_line.texture_mode = Line2D.LINE_TEXTURE_TILE
	_line.joint_mode = Line2D.LINE_JOINT_ROUND
	_line.round_precision = 6
	_line.closed = true
	add_child(_line)
	_rebuild()

func contains(local_point: Vector2) -> bool:
	if kind == Kind.RECT:
		return absf(local_point.x) <= half_size.x and absf(local_point.y) <= half_size.y
	return local_point.length() <= radius + outline_width * 0.5

func contains_global(point: Vector2) -> bool:
	return contains(to_local(point))

func _rebuild() -> void:
	if _fill == null:
		return
	var points := _points()
	_fill.polygon = points
	_fill.color = fill_color
	_scribble.visible = scribble
	if scribble:
		_fill.color.a = fill_color.a * scribble_base
		_scribble.tint = fill_color
		_scribble.set_polygon(points)
	_line.points = points
	_line.default_color = outline_color
	_line.width = outline_width

func _points() -> PackedVector2Array:
	match kind:
		Kind.RECT:
			return _rect_points()
		Kind.STAR:
			return _star_points()
	return _circle_points()

func _circle_points() -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in CIRCLE_STEPS:
		var angle := TAU * i / CIRCLE_STEPS
		var r := radius * (1.0 + wobble * sin(i * 2.3 + 1.1))
		points.append(Vector2.from_angle(angle) * r)
	return points

func _star_points() -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 10:
		var angle := -PI * 0.5 + TAU * i / 10.0
		var r := radius if i % 2 == 0 else radius * 0.46
		r *= 1.0 + wobble * sin(i * 1.7 + 0.4)
		points.append(Vector2.from_angle(angle) * r)
	return points

func _rect_points() -> PackedVector2Array:
	var points := PackedVector2Array()
	var corner := minf(CORNER_RADIUS, minf(half_size.x, half_size.y))
	var centers := [
		Vector2(half_size.x - corner, -half_size.y + corner),
		Vector2(half_size.x - corner, half_size.y - corner),
		Vector2(-half_size.x + corner, half_size.y - corner),
		Vector2(-half_size.x + corner, -half_size.y + corner),
	]
	for side in 4:
		for step in CORNER_STEPS + 1:
			var angle := -PI * 0.5 + side * PI * 0.5 + PI * 0.5 * step / CORNER_STEPS
			var wobble_scale := 1.0 + wobble * 0.5 * sin(side * 3.1 + step * 1.3)
			points.append(centers[side] + Vector2.from_angle(angle) * corner * wobble_scale)
	return points
