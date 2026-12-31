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

func _on_start() -> void:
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
	var stem := SketchStyle.line(SketchStyle.GREEN, 14.0)
	stem.points = [spot, spot + Vector2(0.0, flower_size * 0.4 + stem_length)]
	add_child(stem)
	move_child(stem, 1)
	add_child(flower)
	_flowers[flower] = type

func _make_flower(type: int, width: float) -> SketchShape:
	var look := type / COLORS.size()
	var shape: SketchShape.Kind = SHAPES[look % SHAPES.size()]
	var flower := SketchShape.make(shape, Vector2.ONE * width, COLORS[type % COLORS.size()], pick_art(flower_arts, look), true)
	if flower.texture == null:
		flower.add_child(SketchShape.make(SketchShape.Kind.CIRCLE, Vector2.ONE * width * 0.3, SketchStyle.WHITE))
	return flower

func _add_sign() -> void:
	var sign := SketchShape.make(SketchShape.Kind.RECT, Vector2(400.0, 130.0), SketchStyle.WHITE, sign_art)
	sign.position = Vector2(size.x * 0.5, 90.0)
	add_child(sign)
	var label := SketchStyle.label("PLUCK", 60, SketchStyle.INK)
	label.size = Vector2(220.0, 110.0)
	label.position = Vector2(-180.0, -55.0)
	sign.add_child(label)
	var sample := _make_flower(_target, 100.0)
	sample.position.x = 110.0
	sign.add_child(sample)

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
		create_tween().tween_property(flower, "rotation", PI, 0.25)
		lose()
		return
	_flowers.erase(flower)
	var tween := create_tween().set_parallel()
	tween.tween_property(flower, "position:y", flower.position.y - 160.0, 0.35).set_ease(Tween.EASE_OUT)
	tween.tween_property(flower, "scale", Vector2.ZERO, 0.2).set_delay(0.15)
	_targets_left -= 1
	if _targets_left == 0:
		win()
