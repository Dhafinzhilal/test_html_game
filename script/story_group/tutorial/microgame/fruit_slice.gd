extends MicroGameBase

const THROW: AudioStream = preload("res://source/asset/sfx/pop/pop_01.ogg")
const SLICE: AudioStream = preload("res://source/asset/sfx/knife/knife_01.ogg")
const BURST: AudioStream = preload("res://source/asset/sfx/fizz/fizz_02.ogg")
const COLORS := [Color(0.95, 0.4, 0.38), Color(1.0, 0.68, 0.3), Color(0.5, 0.8, 0.4)]
const JUICES := [Color(1.0, 0.85, 0.3), Color(0.95, 0.35, 0.3), Color(0.6, 0.88, 0.35)]
const TRAIL_POINTS := 10
const TRAIL_FADE := 0.03
const DANGER_RADIUS := 104.0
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
var _trail_core: Line2D
var _trail_wait := 0.0
var _dot: ImageTexture
var _rings: Array[SketchShape] = []
var _time := 0.0

func _on_start() -> void:
	_left = grow_count(first_count, most_count)
	_dot = _make_dot()
	_trail = _add_trail(SketchStyle.OUTLINE, 34.0)
	_trail_core = _add_trail(Color.WHITE, 16.0)
	var can_turns := range(1, _left + can_count)
	can_turns.shuffle()
	can_turns.resize(can_count)
	var tween := create_tween()
	for i in _left + can_count:
		tween.tween_callback(_add_can if i in can_turns else _add_fruit)
		tween.tween_interval(throw_every)

func _add_trail(color: Color, width: float) -> Line2D:
	var taper := Curve.new()
	taper.add_point(Vector2(0.0, 0.1))
	taper.add_point(Vector2(1.0, 1.0))
	var line := SketchStyle.line(color, width)
	line.width_curve = taper
	add_child(line)
	return line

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
	can.outline_color = SketchStyle.RED
	var ring := SketchShape.make(SketchShape.Kind.CIRCLE, Vector2.ONE * DANGER_RADIUS * 2.0, Color.TRANSPARENT)
	ring.outline_color = SketchStyle.RED
	ring.scribble = false
	ring.show_behind_parent = true
	can.add_child(ring)
	_rings.append(ring)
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
	_time += delta
	for ring in _rings:
		ring.scale = Vector2.ONE * (1.0 + 0.1 * sin(_time * 12.0))
	_fade_trail(delta)
	for piece: Node2D in _velocity.keys():
		_velocity[piece] += Vector2(0.0, gravity * delta)
		piece.position += _velocity[piece] * delta
		piece.rotation += (_velocity[piece].x * 0.012 + signf(_velocity[piece].x)) * delta
		if piece.position.y > size.y + fruit_size and _velocity[piece].y > 0.0:
			_drop(piece)

func _fade_trail(delta: float) -> void:
	_trail_wait += delta
	if _trail_wait < TRAIL_FADE:
		return
	_trail_wait = 0.0
	if _trail.get_point_count() > 0:
		_trail.remove_point(0)
		_trail_core.remove_point(0)

func _drop(piece: Node2D) -> void:
	if piece is SketchShape and (piece in _fruits or piece in _cans):
		_throw(piece)
		return
	_velocity.erase(piece)
	piece.queue_free()

func _input(event: InputEvent) -> void:
	if PointerInput.is_press(event):
		_trail.clear_points()
		_trail_core.clear_points()
	if not PointerInput.is_drag(event):
		return
	for line: Line2D in [_trail, _trail_core]:
		line.move_to_front()
		line.add_point(PointerInput.position(event))
		if line.get_point_count() > TRAIL_POINTS:
			line.remove_point(0)
	for fruit: SketchShape in _fruits.keys():
		if PointerInput.swiped(event, fruit.position, fruit_size * 0.5):
			_slice(fruit, event.relative.angle())
	for can in _cans:
		if not is_done() and PointerInput.swiped(event, can.position, fruit_size * 0.35):
			_burst(can)

func _slice(fruit: SketchShape, angle: float) -> void:
	Sfx.play(self, SLICE, randf_range(0.9, 1.2))
	var type: int = _fruits[fruit]
	_splash(fruit.position, JUICES[type], 18)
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
		_velocity[half] = _velocity[fruit] * 0.4 + push * 380.0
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

func _make_dot() -> ImageTexture:
	var image := Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
	for y in 16:
		for x in 16:
			var offset := Vector2(x - 7.5, (y - 7.5) * 1.0)
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, clampf(8.0 - offset.length(), 0.0, 1.0)))
	return ImageTexture.create_from_image(image)

func _splash(at: Vector2, color: Color, amount: int) -> void:
	var splat := SketchShape.make(SketchShape.Kind.STAR, Vector2.ONE * fruit_size * 1.5, color)
	splat.outline_color = color
	splat.position = at
	splat.rotation = randf() * TAU
	splat.scale = Vector2.ONE * 0.4
	add_child(splat)
	var tween := splat.create_tween()
	tween.tween_property(splat, "scale", Vector2.ONE * 1.2, 0.12)
	tween.tween_property(splat, "modulate:a", 0.0, 0.3)
	tween.tween_callback(splat.queue_free)
	var drops := CPUParticles2D.new()
	drops.texture = _dot
	drops.position = at
	drops.one_shot = true
	drops.explosiveness = 1.0
	drops.amount = amount
	drops.lifetime = 0.7
	drops.spread = 180.0
	drops.initial_velocity_min = 180.0
	drops.initial_velocity_max = 520.0
	drops.gravity = Vector2(0.0, gravity)
	drops.scale_amount_min = 0.7
	drops.scale_amount_max = 2.0
	drops.color = color
	drops.finished.connect(drops.queue_free)
	add_child(drops)
	drops.emitting = true

func _shake_screen() -> void:
	var home := position
	var tween := create_tween()
	for i in 6:
		var reach := 22.0 * (1.0 - i / 6.0)
		tween.tween_property(self, "position", home + Vector2(reach if i % 2 == 0 else -reach, randf_range(-reach, reach) * 0.5), 0.04)
	tween.tween_property(self, "position", home, 0.04)

func _burst(can: SketchShape) -> void:
	Sfx.play(self, BURST, 0.7)
	_splash(can.position, SketchStyle.RED, 20)
	can.move_to_front()
	_shake_screen()
	_velocity.erase(can)
	create_tween().tween_property(can, "scale", Vector2.ONE * 3.0, 0.15)
	lose()
