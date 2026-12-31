extends MicroGameBase

const THROW: AudioStream = preload("res://source/asset/sfx/pop/pop_01.ogg")
const SLICE: AudioStream = preload("res://source/asset/sfx/knife/knife_01.ogg")
const BURST: AudioStream = preload("res://source/asset/sfx/fizz/fizz_02.ogg")
const COLORS := [Color(0.95, 0.4, 0.38), Color(1.0, 0.68, 0.3), Color(0.5, 0.8, 0.4)]
const TRAIL_POINTS := 8
const HALF_STEPS := 12

@export var first_count := 3
@export var most_count := 7
@export var can_count := 1
@export var fruit_size := 150.0
@export var can_size := Vector2(96.0, 150.0)
@export var gravity := 900.0
@export var throw_height := Vector2(420.0, 600.0)
@export var throw_every := 0.3

@export_group("Art")
@export var fruit_arts: Array[Texture2D] = []
@export var can_art: Texture2D

var _velocity := {}
var _fruits := {}
var _cans: Array[SketchShape] = []
var _left := 0
var _trail: Line2D

func _on_start() -> void:
	_left = grow_count(first_count, most_count)
	_trail = SketchStyle.line(SketchStyle.OUTLINE, 18.0)
	add_child(_trail)
	var can_turns := range(1, _left + can_count)
	can_turns.shuffle()
	can_turns.resize(can_count)
	var tween := create_tween()
	for i in _left + can_count:
		tween.tween_callback(_add_can if i in can_turns else _add_fruit)
		tween.tween_interval(throw_every)

func _add_fruit() -> void:
	var type := randi() % COLORS.size()
	var fruit := _add_piece(SketchShape.Kind.CIRCLE, Vector2.ONE * fruit_size, COLORS[type], pick_art(fruit_arts, type))
	_fruits[fruit] = type
	_throw(fruit)

func _add_can() -> void:
	var can := _add_piece(SketchShape.Kind.RECT, can_size, SketchStyle.OUTLINE, can_art)
	if can_art == null:
		var label := SketchStyle.label("SODA", 44, SketchStyle.WHITE, 10)
		label.size = Vector2(can_size.y, can_size.x)
		label.position = -label.size * 0.5
		label.pivot_offset = label.size * 0.5
		label.rotation = -PI * 0.5
		can.add_child(label)
	_cans.append(can)
	_throw(can)

func _add_piece(kind: SketchShape.Kind, box: Vector2, color: Color, art: Texture2D) -> SketchShape:
	var piece := SketchShape.make(kind, box, color, art)
	add_child(piece)
	return piece

func _throw(piece: Node2D) -> void:
	var from := randf_range(0.2, 0.8)
	var rise := sqrt(2.0 * gravity * (randf_range(throw_height.x, throw_height.y) + fruit_size))
	piece.position = Vector2(size.x * from, size.y + fruit_size)
	_velocity[piece] = Vector2((0.5 - from) * randf_range(100.0, 500.0), -rise)
	Sfx.play(self, THROW, randf_range(0.8, 1.1), -6.0)

func _process(delta: float) -> void:
	for piece: Node2D in _velocity.keys():
		_velocity[piece] += Vector2(0.0, gravity * delta)
		piece.position += _velocity[piece] * delta
		piece.rotation += _velocity[piece].x * 0.01 * delta
		if piece.position.y > size.y + fruit_size and _velocity[piece].y > 0.0:
			_drop(piece)

func _drop(piece: Node2D) -> void:
	if piece is SketchShape and (piece in _fruits or piece in _cans):
		_throw(piece)
		return
	_velocity.erase(piece)
	piece.queue_free()

func _input(event: InputEvent) -> void:
	if PointerInput.is_press(event) or PointerInput.is_release(event):
		_trail.clear_points()
	if not PointerInput.is_drag(event):
		return
	_trail.move_to_front()
	_trail.add_point(PointerInput.position(event))
	if _trail.get_point_count() > TRAIL_POINTS:
		_trail.remove_point(0)
	for fruit: SketchShape in _fruits.keys():
		if PointerInput.swiped(event, fruit.position, fruit_size * 0.5):
			_slice(fruit, event.relative.angle())
	for can in _cans:
		if not is_done() and PointerInput.swiped(event, can.position, fruit_size * 0.35):
			_burst(can)

func _slice(fruit: SketchShape, angle: float) -> void:
	Sfx.play(self, SLICE, randf_range(0.9, 1.2))
	var type: int = _fruits[fruit]
	for side: float in [0.0, PI]:
		var push := Vector2.from_angle(angle + side + PI * 0.5)
		var half: Node2D
		if fruit.texture:
			half = _cut_art(fruit, angle + side - fruit.rotation)
			half.rotation = fruit.rotation
			half.position = fruit.position + push * 10.0
		else:
			half = _add_piece(SketchShape.Kind.HALF, Vector2.ONE * fruit_size, COLORS[type], null)
			half.rotation = angle + side
			half.position = fruit.position + push * fruit_size * 0.25
		_velocity[half] = _velocity[fruit] * 0.4 + push * 260.0
	_velocity.erase(fruit)
	_fruits.erase(fruit)
	fruit.queue_free()
	_left -= 1
	if _left == 0:
		win()

func _cut_art(fruit: SketchShape, angle: float) -> Polygon2D:
	var art := fruit.texture
	var points := PackedVector2Array()
	for i in HALF_STEPS + 1:
		points.append(Vector2.from_angle(angle + PI * i / HALF_STEPS) * art.get_size().length() * 0.5)
	var box := Rect2(art.get_size() * -0.5, art.get_size())
	var corners := PackedVector2Array([box.position, Vector2(box.end.x, box.position.y), box.end, Vector2(box.position.x, box.end.y)])
	var half := Polygon2D.new()
	half.polygon = Geometry2D.intersect_polygons(points, corners)[0]
	half.texture = (art as MaskedArt).atlas if art is MaskedArt else art
	half.texture_offset = art.get_size() * 0.5
	half.material = fruit.get_art_material()
	half.scale = Vector2.ONE * fruit_size / maxf(art.get_width(), art.get_height())
	add_child(half)
	return half

func _burst(can: SketchShape) -> void:
	Sfx.play(self, BURST, 0.7)
	_velocity.erase(can)
	create_tween().tween_property(can, "scale", Vector2.ONE * 3.0, 0.15)
	lose()
