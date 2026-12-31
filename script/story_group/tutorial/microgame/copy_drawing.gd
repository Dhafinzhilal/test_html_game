extends MicroGameBase

const START: AudioStream = preload("res://source/asset/sfx/click/click_02.ogg")
const WIPE: AudioStream = preload("res://source/asset/sfx/paper/paper_crunch_01.ogg")
const STAR_ART: MaskedArt = preload("res://source/asset/story_group/tutorial/microgame/star.tres")
const STEP := 8.0

@export var model_scale := 1.1
@export var paper_size := Vector2(560.0, 500.0)
@export_range(0.03, 0.15, 0.005) var max_error := 0.075
@export var wipe_ratio := 0.85

@export_group("Art")
@export var paper_art: Texture2D
@export var pencil_art: Texture2D

@onready var _shapes: Node2D = $Shapes

var _paper: SketchShape
var _pencil: SketchShape
var _strokes: Array[Line2D] = []
var _model := PackedVector2Array()
var _drawn := PackedVector2Array()
var _drawing := false
var _start_dot: SketchShape
var _dot_time := 0.0

func _on_start() -> void:
	var sheet := _add_paper(Vector2(size.x * 0.5 - 330.0, 360.0), Vector2(400.0, 420.0))
	sheet.fill_color = Color(1.0, 0.93, 0.68)
	sheet.rotation = -0.04
	_paper = _add_paper(Vector2(size.x * 0.5 + 220.0, 360.0), paper_size)
	_add_label("THIS", Vector2(sheet.position.x, 118.0))
	_add_label("DRAW HERE", Vector2(_paper.position.x, 76.0))
	var shape: Path2D = _shapes.get_children().pick_random()
	_shapes.hide()
	var points := shape.curve.tessellate_even_length(5, STEP)
	_model = _normalize(points)
	var line := SketchStyle.line(SketchStyle.INK, 16.0)
	line.position = sheet.position
	for point in points:
		line.add_point(point * model_scale)
	add_child(line)
	_pencil = SketchShape.make(SketchShape.Kind.RECT, Vector2(34.0, 150.0), SketchStyle.YELLOW, pencil_art)
	_pencil.rotation = 0.5
	add_child(_pencil)
	_move_pencil(_paper.position + points[0] * model_scale)
	_start_dot = SketchShape.make(SketchShape.Kind.CIRCLE, Vector2.ONE * 44.0, SketchStyle.GREEN)
	_start_dot.position = _paper.position + points[0] * model_scale
	add_child(_start_dot)
	_pencil.move_to_front()
	decided.connect(_show_result)

func _process(delta: float) -> void:
	_dot_time += delta
	_start_dot.scale = Vector2.ONE * (1.0 + 0.25 * sin(_dot_time * 8.0))

func _add_label(text: String, center: Vector2) -> void:
	var label := SketchStyle.label(text, 54, Color.WHITE, 18)
	label.size = Vector2(440.0, 70.0)
	label.position = center - label.size * 0.5
	add_child(label)

func _add_paper(center: Vector2, box: Vector2) -> SketchShape:
	var paper := SketchShape.make(SketchShape.Kind.RECT, box, SketchStyle.WHITE, paper_art)
	paper.position = center
	paper.scribble = false
	add_child(paper)
	_add_shadow(paper, box)
	return paper

func _input(event: InputEvent) -> void:
	if PointerInput.is_press(event) and _paper.contains_global(PointerInput.position(event)):
		_begin_stroke(PointerInput.position(event))
	elif PointerInput.is_drag(event) and _drawing:
		_extend_stroke(PointerInput.position(event))
	elif PointerInput.is_release(event) and _drawing:
		_drawing = false
		_check()

func _begin_stroke(point: Vector2) -> void:
	Sfx.play(self, START)
	_drawing = true
	_start_dot.hide()
	var line := SketchStyle.line(SketchStyle.TEXT, 18.0)
	add_child(line)
	_strokes.append(line)
	_pencil.move_to_front()
	_add_ink(point)

func _extend_stroke(point: Vector2) -> void:
	var half := paper_size * 0.5
	point = point.clamp(_paper.position - half, _paper.position + half)
	var last := _drawn[-1]
	for i in int(last.distance_to(point) / STEP):
		_add_ink(_drawn[-1].move_toward(point, STEP))

func _add_ink(point: Vector2) -> void:
	_drawn.append(point)
	_strokes[-1].add_point(point)
	_move_pencil(point)

func _move_pencil(point: Vector2) -> void:
	_pencil.position = point - Vector2(0.0, 80.0).rotated(_pencil.rotation)

func _check() -> void:
	var drawn := _normalize(_drawn)
	if maxf(_error(_model, drawn), _error(drawn, _model)) <= max_error:
		win()
	elif _length(drawn) > _length(_model) * wipe_ratio:
		_wipe()

func _wipe() -> void:
	Sfx.play(self, WIPE, 1.4, -8.0)
	_drawn.clear()
	_start_dot.show()
	_show_wrong()
	for line in _strokes:
		line.default_color = SketchStyle.RED
		var tween := create_tween()
		tween.tween_property(line, "modulate:a", 0.0, 0.3)
		tween.tween_callback(line.queue_free)
	_strokes.clear()

func _show_result(won: bool) -> void:
	_start_dot.hide()
	if not won:
		_make_cross()
		return
	for line in _strokes:
		line.default_color = SketchStyle.GREEN
	_pencil.hide()
	_burst(_paper.position)
	var tick := _make_mark([PackedVector2Array([Vector2(-110.0, 0.0), Vector2(-35.0, 80.0), Vector2(120.0, -100.0)])], SketchStyle.GREEN)
	tick.scale = Vector2.ONE * 2.2
	create_tween().tween_property(tick, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _show_wrong() -> void:
	var cross := _make_cross()
	var fade := create_tween()
	fade.tween_interval(0.2)
	fade.tween_property(cross, "modulate:a", 0.0, 0.2)
	fade.tween_callback(cross.queue_free)
	var shake := create_tween()
	for i in 4:
		shake.tween_property(_paper, "rotation", 0.03 if i % 2 == 0 else -0.03, 0.05)
	shake.tween_property(_paper, "rotation", 0.0, 0.05)

func _make_cross() -> Node2D:
	return _make_mark([
		PackedVector2Array([Vector2(-90.0, -90.0), Vector2(90.0, 90.0)]),
		PackedVector2Array([Vector2(90.0, -90.0), Vector2(-90.0, 90.0)]),
	], SketchStyle.RED)

func _make_mark(lines: Array[PackedVector2Array], color: Color) -> Node2D:
	var mark := Node2D.new()
	mark.position = _paper.position
	add_child(mark)
	for points in lines:
		var line := SketchStyle.line(color, 38.0)
		line.points = points
		mark.add_child(line)
	return mark

func _add_shadow(parent: Node2D, box: Vector2) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.0, 0.0, 0.0, 0.22)
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.12)
	style.shadow_size = 10
	style.set_corner_radius_all(20)
	var shadow := Panel.new()
	shadow.add_theme_stylebox_override("panel", style)
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shadow.show_behind_parent = true
	shadow.size = box
	shadow.position = box * -0.5 + Vector2(10.0, 14.0)
	parent.add_child(shadow)

func _burst(point: Vector2, amount := 12) -> void:
	var group := Node2D.new()
	group.position = point
	add_child(group)
	var art_material := STAR_ART.make_material(STAR_ART.fill_color)
	var tween := create_tween().set_parallel()
	for i in amount:
		var spark := Sprite2D.new()
		spark.texture = STAR_ART
		spark.material = art_material
		spark.scale = Vector2.ONE * randf_range(0.3, 0.5)
		group.add_child(spark)
		var target := Vector2.from_angle(TAU * i / amount) * randf_range(170.0, 290.0)
		tween.tween_property(spark, "position", target, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(spark, "rotation", randf_range(-4.0, 4.0), 0.6)
		tween.tween_property(spark, "scale", Vector2.ZERO, 0.25).set_delay(0.35)
	tween.chain().tween_callback(group.queue_free)

static func _normalize(points: PackedVector2Array) -> PackedVector2Array:
	var box := Rect2(points[0], Vector2.ZERO)
	for point in points:
		box = box.expand(point)
	var longest := maxf(box.size.x, box.size.y)
	var scale_box := box.size.maxf(maxf(longest * 0.4, 1.0))
	var result := PackedVector2Array()
	for point in points:
		result.append((point - box.get_center()) / scale_box)
	return result

static func _error(points: PackedVector2Array, others: PackedVector2Array) -> float:
	var total := 0.0
	for point in points:
		var nearest := INF
		for other in others:
			nearest = minf(nearest, point.distance_to(other))
		total += nearest
	return total / points.size()

static func _length(points: PackedVector2Array) -> float:
	var total := 0.0
	for i in range(1, points.size()):
		total += points[i - 1].distance_to(points[i])
	return total
