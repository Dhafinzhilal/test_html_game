@tool
class_name SketchShape
extends Node2D

enum Kind { CIRCLE, RECT, STAR, HALF }

const CIRCLE_STEPS := 36
const CORNER_STEPS := 6
const CORNER_RADIUS := 26.0

const SHOW_IF := {
	"kind": {
		"radius": [Kind.CIRCLE, Kind.STAR, Kind.HALF],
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
@export var texture: Texture2D:
	set(value):
		texture = value
		_rebuild()
@export var tint_texture := false:
	set(value):
		tint_texture = value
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

var _back: Polygon2D
var _fill: Polygon2D
var _scribble: ScribbleFill
var _line: Line2D
var _sprite: Sprite2D

static func make(shape: Kind, box: Vector2, color: Color, art: Texture2D = null, tint := false) -> SketchShape:
	var node := SketchShape.new()
	node.kind = shape
	node.radius = box.x * 0.5
	node.half_size = box * 0.5
	node.fill_color = color
	node.texture = art
	node.tint_texture = tint
	node.outline_width = clampf(minf(box.x, box.y) * 0.1, 7.0, 16.0)
	return node

func _validate_property(property: Dictionary) -> void:
	InspectorFilter.apply(self, property, SHOW_IF)

func _ready() -> void:
	if Engine.is_editor_hint():
		return
	_back = Polygon2D.new()
	_back.material = SketchStyle.BACK_MATERIAL
	add_child(_back, false, INTERNAL_MODE_FRONT)
	_fill = Polygon2D.new()
	_fill.material = SketchStyle.MATERIAL
	add_child(_fill, false, INTERNAL_MODE_FRONT)
	_scribble = ScribbleFill.new()
	_scribble.material = SketchStyle.MATERIAL
	add_child(_scribble, false, INTERNAL_MODE_FRONT)
	_line = Line2D.new()
	_line.material = SketchStyle.INK_MATERIAL
	_line.texture_mode = Line2D.LINE_TEXTURE_TILE
	_line.joint_mode = Line2D.LINE_JOINT_ROUND
	_line.round_precision = 6
	_line.closed = true
	add_child(_line, false, INTERNAL_MODE_FRONT)
	_sprite = Sprite2D.new()
	_sprite.material = SketchStyle.SPRITE_MATERIAL
	add_child(_sprite, false, INTERNAL_MODE_FRONT)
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
	_back.visible = texture == null and fill_color.a > 0.0
	_fill.visible = texture == null
	_line.visible = texture == null
	_scribble.visible = texture == null and scribble
	_sprite.texture = texture
	if texture:
		var fit := _box_size() / texture.get_size()
		_sprite.scale = Vector2.ONE * minf(fit.x, fit.y)
		_sprite.material = _art_material()
		return
	var points := _points()
	_back.polygon = points
	_fill.polygon = points
	_fill.color = fill_color
	if scribble:
		_fill.color.a = fill_color.a * scribble_base
		_scribble.tint = fill_color
		_scribble.set_polygon(points)
	_line.points = points
	_line.default_color = outline_color
	_line.width = outline_width

func _art_material() -> Material:
	var art := texture as MaskedArt
	if art == null:
		return SketchStyle.SPRITE_MATERIAL
	return art.make_material(fill_color if tint_texture else art.fill_color)

func get_art_material() -> Material:
	return _sprite.material

func _box_size() -> Vector2:
	match kind:
		Kind.RECT:
			return half_size * 2.0
		Kind.HALF:
			return Vector2(radius * 2.0, radius)
	return Vector2.ONE * radius * 2.0

func _points() -> PackedVector2Array:
	match kind:
		Kind.RECT:
			return _rect_points()
		Kind.STAR:
			return _star_points()
		Kind.HALF:
			return _half_points()
	return _circle_points()

func _circle_points() -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in CIRCLE_STEPS:
		var angle := TAU * i / CIRCLE_STEPS
		var r := radius * (1.0 + wobble * sin(i * 2.3 + 1.1))
		points.append(Vector2.from_angle(angle) * r)
	return points

func _half_points() -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in CIRCLE_STEPS / 2 + 1:
		var angle := TAU * i / CIRCLE_STEPS
		points.append(Vector2.from_angle(angle) * radius - Vector2(0.0, radius * 0.5))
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
