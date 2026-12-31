@tool
class_name ScribbleFill
extends Node2D

const STROKES: Array[Texture2D] = [
	preload("res://source/asset/ui/scribble/stroke_00.png"),
	preload("res://source/asset/ui/scribble/stroke_01.png"),
	preload("res://source/asset/ui/scribble/stroke_02.png"),
	preload("res://source/asset/ui/scribble/stroke_03.png"),
	preload("res://source/asset/ui/scribble/stroke_04.png"),
	preload("res://source/asset/ui/scribble/stroke_05.png"),
	preload("res://source/asset/ui/scribble/stroke_06.png"),
	preload("res://source/asset/ui/scribble/stroke_07.png"),
	preload("res://source/asset/ui/scribble/stroke_08.png"),
	preload("res://source/asset/ui/scribble/stroke_09.png"),
]

@export var tint := Color(0.99, 0.86, 0.4):
	set(value):
		if tint == value:
			return
		tint = value
		queue_redraw()
@export_range(20.0, 220.0, 1.0) var stroke_length := 80.0:
	set(value):
		if stroke_length == value:
			return
		stroke_length = value
		_mark_dirty()
@export_range(0.2, 5.0, 0.05) var density := 2.5:
	set(value):
		if density == value:
			return
		density = value
		_mark_dirty()
@export_range(-90.0, 90.0, 1.0) var angle := -35.0:
	set(value):
		if angle == value:
			return
		angle = value
		_mark_dirty()
@export_range(0.0, 90.0, 1.0) var angle_jitter := 15.0:
	set(value):
		if angle_jitter == value:
			return
		angle_jitter = value
		_mark_dirty()
@export_range(0.1, 1.0, 0.01) var opacity := 0.6:
	set(value):
		if opacity == value:
			return
		opacity = value
		_mark_dirty()
@export var random_seed := 7:
	set(value):
		if random_seed == value:
			return
		random_seed = value
		_mark_dirty()

var _polygon := PackedVector2Array()
var _strokes: Array[Dictionary] = []
var _dirty := true

func set_polygon(polygon: PackedVector2Array) -> void:
	if _polygon == polygon:
		return
	_polygon = polygon
	_mark_dirty()

func _mark_dirty() -> void:
	_dirty = true
	queue_redraw()

func _draw() -> void:
	if _dirty:
		_generate()
	for s in _strokes:
		draw_set_transform(s.pos, s.rot, Vector2.ONE)
		var size: Vector2 = s.size
		draw_texture_rect(s.tex, Rect2(-size * 0.5, size), false, Color(tint, s.alpha))

func _generate() -> void:
	_dirty = false
	_strokes.clear()
	if _polygon.size() < 3:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = random_seed
	var low := _polygon[0]
	var high := _polygon[0]
	for p in _polygon:
		low = Vector2(minf(low.x, p.x), minf(low.y, p.y))
		high = Vector2(maxf(high.x, p.x), maxf(high.y, p.y))
	var box := high - low
	var wanted := int(box.x * box.y / (stroke_length * stroke_length * 0.12) * density * 0.5)
	for attempt in wanted * 6:
		if _strokes.size() >= wanted:
			break
		var center := low + Vector2(rng.randf() * box.x, rng.randf() * box.y)
		if not Geometry2D.is_point_in_polygon(center, _polygon):
			continue
		var length := stroke_length * rng.randf_range(0.7, 1.2)
		var direction := Vector2.from_angle(deg_to_rad(angle + rng.randf_range(-angle_jitter, angle_jitter)))
		if not _inside(center + direction * length * 0.4) or not _inside(center - direction * length * 0.4):
			continue
		var tex := STROKES[rng.randi() % STROKES.size()]
		_strokes.append({
			"tex": tex,
			"pos": center,
			"rot": direction.angle(),
			"size": Vector2(length, length * tex.get_height() / tex.get_width()),
			"alpha": opacity * rng.randf_range(0.7, 1.0),
		})
	_strokes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.tex.get_rid() < b.tex.get_rid())

func _inside(point: Vector2) -> bool:
	return Geometry2D.is_point_in_polygon(point, _polygon)
