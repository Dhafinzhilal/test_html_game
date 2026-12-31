extends MicroGameBase

const RUSTLE: AudioStream = preload("res://source/asset/sfx/paper/paper_crunch_01.ogg")
const FALL: AudioStream = preload("res://source/asset/sfx/wood/something_on_wood_03.ogg")
const LEAF_COLOR := Color(0.66, 0.88, 0.38)
const MOST_LEAN := 0.24
const HAND_AT := Vector2(0.0, -190.0)
const CROWN_CENTER := Vector2(0.0, -380.0)
const FRUIT_CENTER := Vector2(0.0, -420.0)

@export var first_count := 3
@export var most_count := 7
@export var rub_per_fruit := 420.0
@export var rub_radius := 330.0
@export var fruit_size := 84.0

@export_group("Art")
@export var tree_art: Texture2D
@export var tree_height := 620.0
@export var fruit_art: Texture2D

var _tree := Node2D.new()
var _fruits: Array[SketchShape] = []
var _rubbed := 0.0
var _leaves: CPUParticles2D
var _counter: Label
var _hand := Node2D.new()
var _energy := 0.0
var _time := 0.0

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
		fruit.position = FRUIT_CENTER + Vector2.from_angle(turn + TAU * i / count) * randf_range(85.0, 110.0)
		_tree.add_child(fruit)
		_fruits.append(fruit)
	_fruits.shuffle()
	_add_leaves()
	_add_counter()
	_add_hand()

func _add_hand() -> void:
	for texture: Texture2D in [ControlHint.HAND_BACK, ControlHint.HAND]:
		var sprite := Sprite2D.new()
		sprite.texture = texture
		sprite.region_enabled = true
		sprite.region_rect = ControlHint.HAND_REGION
		sprite.material = SketchStyle.BACK_MATERIAL if texture == ControlHint.HAND_BACK else SketchStyle.SPRITE_MATERIAL
		_hand.add_child(sprite)
	_hand.scale = Vector2.ONE * 2.4
	_hand.position = _tree.position + HAND_AT
	add_child(_hand)

func _add_leaves() -> void:
	_leaves = CPUParticles2D.new()
	_leaves.texture = _make_leaf()
	_leaves.position = _tree.position + CROWN_CENTER
	_leaves.emitting = false
	_leaves.amount = 18
	_leaves.lifetime = 1.1
	_leaves.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
	_leaves.emission_rect_extents = Vector2(220.0, 110.0)
	_leaves.spread = 180.0
	_leaves.initial_velocity_min = 40.0
	_leaves.initial_velocity_max = 160.0
	_leaves.gravity = Vector2(0.0, 420.0)
	_leaves.angle_max = 360.0
	_leaves.angular_velocity_min = -240.0
	_leaves.angular_velocity_max = 240.0
	_leaves.scale_amount_min = 1.8
	_leaves.scale_amount_max = 3.0
	_leaves.color = LEAF_COLOR
	add_child(_leaves)

func _make_leaf() -> ImageTexture:
	var image := Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
	for y in 16:
		for x in 16:
			var offset := Vector2(x - 7.5, (y - 7.5) * 2.0)
			image.set_pixel(x, y, Color(1.0, 1.0, 1.0, clampf(8.0 - offset.length(), 0.0, 1.0)))
	return ImageTexture.create_from_image(image)

func _add_counter() -> void:
	var icon := SketchShape.make(SketchShape.Kind.CIRCLE, Vector2.ONE * 90.0, SketchStyle.RED, fruit_art)
	icon.position = Vector2(size.x - 190.0, 90.0)
	add_child(icon)
	_counter = SketchStyle.label(str(_fruits.size()), 84, Color.WHITE, 18)
	_counter.size = Vector2(100.0, 100.0)
	_counter.position = Vector2(size.x - 140.0, 40.0)
	_counter.pivot_offset = _counter.size * 0.5
	add_child(_counter)

func _add_part(part: SketchShape, at: Vector2) -> void:
	part.position = at
	_tree.add_child(part)

func _process(delta: float) -> void:
	_time += delta
	var swing := sin(_time * 9.0) if _hand.visible else 0.0
	_hand.position.x = _tree.position.x + swing * 90.0
	_tree.rotation = lerpf(_tree.rotation, swing * 0.06, minf(delta * 8.0, 1.0))
	_energy = move_toward(_energy, 0.0, delta * 3.0)
	_leaves.emitting = _energy > 0.2
	for fruit in _fruits:
		fruit.rotation = sin(_time * 34.0 + fruit.position.x) * 0.45 * _energy

func _input(event: InputEvent) -> void:
	if not PointerInput.is_drag(event):
		return
	if not PointerInput.swiped(event, _tree.position + CROWN_CENTER, rub_radius):
		return
	_tree.rotation = clampf(_tree.rotation + event.relative.x * 0.0022, -MOST_LEAN, MOST_LEAN)
	_energy = 1.0
	_hand.hide()
	_rubbed += event.relative.length()
	while _rubbed >= rub_per_fruit and not _fruits.is_empty():
		_rubbed -= rub_per_fruit
		_drop(_fruits.pop_back())
	if _fruits.is_empty() and not is_done():
		_cheer()
		win()

func _cheer() -> void:
	var tween := _tree.create_tween()
	tween.tween_property(_tree, "scale", Vector2(1.08, 0.9), 0.1)
	tween.tween_property(_tree, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

func _drop(fruit: SketchShape) -> void:
	Sfx.play(self, RUSTLE, randf_range(1.2, 1.6), -10.0)
	fruit.reparent(self)
	_counter.text = str(_fruits.size())
	_counter.scale = Vector2.ONE * 1.5
	_counter.create_tween().tween_property(_counter, "scale", Vector2.ONE, 0.2)
	var ground := size.y - 100.0 - randf() * 30.0
	var tween := create_tween()
	tween.tween_property(fruit, "position:y", ground, 0.45).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(fruit, "position:x", fruit.position.x + randf_range(-90.0, 90.0), 0.45)
	tween.parallel().tween_property(fruit, "rotation", randf_range(-4.0, 4.0), 0.45)
	tween.parallel().tween_callback(Sfx.play.bind(self, FALL)).set_delay(0.16)
