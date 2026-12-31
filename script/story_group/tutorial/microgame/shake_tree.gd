extends MicroGameBase

const RUSTLE: AudioStream = preload("res://source/asset/sfx/paper/paper_crunch_01.ogg")
const FALL: AudioStream = preload("res://source/asset/sfx/wood/something_on_wood_03.ogg")
const CROWN_CENTER := Vector2(0.0, -380.0)

@export var first_count := 3
@export var most_count := 7
@export var rub_per_fruit := 420.0
@export var rub_radius := 330.0
@export var fruit_size := 84.0

@export_group("Art")
@export var tree_art: Texture2D
@export var tree_height := 550.0
@export var fruit_art: Texture2D

var _tree := Node2D.new()
var _fruits: Array[SketchShape] = []
var _rubbed := 0.0

func _on_start() -> void:
	_tree.position = Vector2(size.x * 0.5, size.y - 80.0)
	add_child(_tree)
	if tree_art:
		_add_part(SketchShape.make(SketchShape.Kind.RECT, Vector2.ONE * tree_height, Color.WHITE, tree_art), Vector2(0.0, tree_height * -0.5))
	else:
		_add_part(SketchShape.make(SketchShape.Kind.RECT, Vector2(110.0, 240.0), Color(0.8, 0.6, 0.42)), Vector2(0.0, -120.0))
		_add_part(SketchShape.make(SketchShape.Kind.CIRCLE, Vector2.ONE * 440.0, Color(0.55, 0.82, 0.45)), CROWN_CENTER)
	var count := grow_count(first_count, most_count)
	var turn := randf() * TAU
	for i in count:
		var fruit := SketchShape.make(SketchShape.Kind.CIRCLE, Vector2.ONE * fruit_size, SketchStyle.RED, fruit_art)
		fruit.position = CROWN_CENTER + Vector2.from_angle(turn + TAU * i / count) * randf_range(85.0, 110.0)
		_tree.add_child(fruit)
		_fruits.append(fruit)
	_fruits.shuffle()

func _add_part(part: SketchShape, at: Vector2) -> void:
	part.position = at
	_tree.add_child(part)

func _process(delta: float) -> void:
	_tree.rotation = lerpf(_tree.rotation, 0.0, minf(delta * 10.0, 1.0))

func _input(event: InputEvent) -> void:
	if not PointerInput.is_drag(event):
		return
	if not PointerInput.swiped(event, _tree.position + CROWN_CENTER, rub_radius):
		return
	_tree.rotation = clampf(_tree.rotation + event.relative.x * 0.0008, -0.12, 0.12)
	_rubbed += event.relative.length()
	while _rubbed >= rub_per_fruit and not _fruits.is_empty():
		_rubbed -= rub_per_fruit
		_drop(_fruits.pop_back())
	if _fruits.is_empty():
		win()

func _drop(fruit: SketchShape) -> void:
	Sfx.play(self, RUSTLE, randf_range(1.2, 1.6), -10.0)
	fruit.reparent(self)
	var ground := size.y - 100.0 - randf() * 30.0
	var tween := create_tween()
	tween.tween_property(fruit, "position:y", ground, 0.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(fruit, "position:x", fruit.position.x + randf_range(-60.0, 60.0), 0.45)
	tween.parallel().tween_callback(Sfx.play.bind(self, FALL)).set_delay(0.16)
