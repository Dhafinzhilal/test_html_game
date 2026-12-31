class_name ScribbleGradient
extends ColorRect

const ART: Texture2D = preload("res://source/asset/story_group/tutorial/microgame/polaroid.png")
const SCRIBBLE := Rect2(18.0, 206.0, 226.0, 146.0)

@export var ink := SketchStyle.INK
@export_range(0.0, 1.0, 0.01) var top_opacity := 0.9
@export_range(0.0, 1.0, 0.01) var bottom_opacity := 0.1
@export var tiles := Vector2i(3, 3)

func _ready() -> void:
	resized.connect(queue_redraw)

func _draw() -> void:
	var tile := size / Vector2(tiles)
	for row in tiles.y:
		var top := Color(ink, lerpf(top_opacity, bottom_opacity, float(row) / tiles.y))
		var bottom := Color(ink, lerpf(top_opacity, bottom_opacity, float(row + 1) / tiles.y))
		for column in tiles.x:
			var box := Rect2(Vector2(column, row) * tile, tile)
			draw_polygon(_corners(box), [top, top, bottom, bottom], _uvs(column % 2 == 1, row % 2 == 1), ART)

func _corners(box: Rect2) -> PackedVector2Array:
	return [box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)]

func _uvs(flip_x: bool, flip_y: bool) -> PackedVector2Array:
	var from := SCRIBBLE.position / ART.get_size()
	var to := SCRIBBLE.end / ART.get_size()
	if flip_x:
		from = Vector2(to.x, from.y)
		to = Vector2(SCRIBBLE.position.x / ART.get_width(), to.y)
	if flip_y:
		from = Vector2(from.x, to.y)
		to = Vector2(to.x, SCRIBBLE.position.y / ART.get_height())
	return [from, Vector2(to.x, from.y), to, Vector2(from.x, to.y)]
