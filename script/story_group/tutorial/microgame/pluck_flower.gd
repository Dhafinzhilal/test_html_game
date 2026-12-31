extends MicroGameBase

const PLUCK: AudioStream = preload("res://source/asset/sfx/pop/pop_01.ogg")
const COLORS := [Color(0.95, 0.5, 0.6), Color(0.98, 0.8, 0.3), Color(0.6, 0.6, 0.95)]
const SHAPES := [SketchShape.Kind.CIRCLE, SketchShape.Kind.STAR]
const COLUMNS := 5
const ROWS := 2

@export var first_count := 6
@export var most_count := 10
@export var first_targets := 2
@export var most_targets := 4
@export var flower_size := 130.0
@export var stem_length := 100.0
@export var field := Rect2(80.0, 200.0, 80.0, 80.0)

@export_group("Art")
@export var flower_arts: Array[Texture2D] = []
@export var sign_art: Texture2D

var _target := 0
var _targets_left := 0
var _flowers := {}
var _time := 0.0
var _petal: ImageTexture
var _sign: SketchShape
var _sample: SketchShape
var _count: Label

func _on_start() -> void:
	_petal = _make_petal()
	var looks := SHAPES.size() if flower_arts.is_empty() else flower_arts.size()
	var types := range(COLORS.size() * looks)
	types.shuffle()
	_target = types.pop_back()
	_targets_left = grow_count(first_targets, most_targets)
	var spots := _make_spots()
	for i in grow_count(first_count, most_count):
		_plant(_target if i < _targets_left else types[i % types.size()], spots[i])
	_add_sign()

func _make_spots() -> Array[Vector2]:
	var cell := (size - field.position - field.size) / Vector2(COLUMNS, ROWS)
	var spots: Array[Vector2] = []
	for i in COLUMNS * ROWS:
		var center := field.position + cell * (Vector2(i % COLUMNS, i / COLUMNS) + Vector2(0.5, 0.3))
		spots.append(center + Vector2(randf_range(-0.15, 0.15) * cell.x, randf_range(-12.0, 12.0)))
	spots.shuffle()
	return spots

func _plant(type: int, spot: Vector2) -> void:
	var flower := _make_flower(type, flower_size)
	flower.position = spot
	var length := flower_size * 0.4 + stem_length
	var bend := randf_range(-16.0, 16.0)
	var stem := SketchStyle.line(SketchStyle.GREEN, 16.0)
	stem.points = [spot, spot + Vector2(bend, length * 0.5), spot + Vector2(0.0, length)]
	_add_leaf(stem, spot + Vector2(bend * 0.6, length * 0.8), Vector2(52.0, -34.0))
	_add_leaf(stem, spot + Vector2(bend * 0.4, length * 0.9), Vector2(-52.0, -30.0))
	add_child(stem)
	move_child(stem, 1)
	add_child(flower)
	_flowers[flower] = type

func _add_leaf(stem: Line2D, from: Vector2, reach: Vector2) -> void:
	var shape := Curve.new()
	shape.add_point(Vector2(0.0, 0.2))
	shape.add_point(Vector2(0.5, 1.0))
	shape.add_point(Vector2(1.0, 0.1))
	var leaf := SketchStyle.line(SketchStyle.GREEN, 28.0)
	leaf.width_curve = shape
	leaf.points = [from, from + reach * 0.35, from + reach * 0.7, from + reach]
	stem.add_child(leaf)

func _make_petal() -> ImageTexture:
	var image := Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
	for y in 16:
		for x in 16:
			var offset := Vector2(x - 7.5, (y - 7.5) * 1.7)
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, clampf(8.0 - offset.length(), 0.0, 1.0)))
	return ImageTexture.create_from_image(image)

func _make_flower(type: int, width: float) -> SketchShape:
	var look := type / COLORS.size()
	var shape: SketchShape.Kind = SHAPES[look % SHAPES.size()]
	var flower := SketchShape.make(shape, Vector2.ONE * width, COLORS[type % COLORS.size()], pick_art(flower_arts, look), true)
	if flower.texture == null:
		flower.add_child(SketchShape.make(SketchShape.Kind.CIRCLE, Vector2.ONE * width * 0.3, SketchStyle.WHITE))
	return flower

func _add_sign() -> void:
	_sign = SketchShape.make(SketchShape.Kind.RECT, Vector2(640.0, 156.0), Color.WHITE, sign_art)
	_sign.scribble = false
	_sign.position = Vector2(size.x * 0.5, 90.0)
	add_child(_sign)
	var label := SketchStyle.label("PLUCK", 72, SketchStyle.INK)
	label.size = Vector2(240.0, 130.0)
	label.position = Vector2(-295.0, -65.0)
	_sign.add_child(label)
	_sample = _make_flower(_target, 140.0)
	_sample.position.x = 65.0
	_sign.add_child(_sample)
	_count = SketchStyle.label("x%d" % _targets_left, 80, SketchStyle.INK)
	_count.size = Vector2(130.0, 130.0)
	_count.position = Vector2(160.0, -65.0)
	_count.pivot_offset = _count.size * 0.5
	_sign.add_child(_count)

func _process(delta: float) -> void:
	_time += delta
	_sample.scale = Vector2.ONE * (1.0 + 0.07 * sin(_time * 8.0))
	if is_done():
		return
	for flower: SketchShape in _flowers:
		flower.rotation = 0.16 * sin(_time * 3.5 + flower.position.x * 0.01)

func _input(event: InputEvent) -> void:
	if not PointerInput.is_press(event):
		return
	for flower: SketchShape in _flowers:
		if flower.contains_global(PointerInput.position(event)):
			_pluck(flower)
			return

func _pluck(flower: SketchShape) -> void:
	Sfx.play(self, PLUCK, randf_range(0.9, 1.2))
	if _flowers[flower] != _target:
		_wilt(flower)
		lose()
		return
	_flowers.erase(flower)
	_burst_petals(flower)
	flower.move_to_front()
	var tween := flower.create_tween()
	tween.tween_property(flower, "scale", Vector2.ONE * 1.35, 0.08)
	tween.tween_property(flower, "position", _sign.position + _sample.position, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.parallel().tween_property(flower, "rotation", TAU, 0.3)
	tween.parallel().tween_property(flower, "scale", Vector2.ONE * 0.5, 0.3)
	tween.tween_callback(flower.hide)
	_targets_left -= 1
	_count.text = "x%d" % _targets_left
	_count.scale = Vector2.ONE * 1.5
	_count.create_tween().tween_property(_count, "scale", Vector2.ONE, 0.25)
	if _targets_left == 0:
		win()

func _burst_petals(flower: SketchShape) -> void:
	var petals := CPUParticles2D.new()
	petals.texture = _petal
	petals.position = flower.position
	petals.one_shot = true
	petals.explosiveness = 1.0
	petals.amount = 14
	petals.lifetime = 0.8
	petals.direction = Vector2.UP
	petals.spread = 110.0
	petals.initial_velocity_min = 140.0
	petals.initial_velocity_max = 380.0
	petals.gravity = Vector2(0.0, 500.0)
	petals.angle_max = 360.0
	petals.angular_velocity_min = -300.0
	petals.angular_velocity_max = 300.0
	petals.scale_amount_min = 1.2
	petals.scale_amount_max = 2.2
	petals.color = flower.fill_color
	petals.finished.connect(petals.queue_free)
	add_child(petals)
	petals.emitting = true

func _wilt(flower: SketchShape) -> void:
	var home := flower.position
	var tween := flower.create_tween()
	for i in 4:
		tween.tween_property(flower, "position:x", home.x + (18.0 if i % 2 == 0 else -18.0), 0.04)
	tween.tween_property(flower, "position", home + Vector2(44.0, 60.0), 0.25)
	tween.parallel().tween_property(flower, "rotation", PI * 0.8, 0.25)
	tween.parallel().tween_property(flower, "modulate", Color(0.5, 0.45, 0.4), 0.25)
	for other: SketchShape in _flowers:
		if _flowers[other] == _target:
			var hop := other.create_tween()
			hop.tween_property(other, "scale", Vector2.ONE * 1.35, 0.12)
			hop.tween_property(other, "scale", Vector2.ONE, 0.2)
