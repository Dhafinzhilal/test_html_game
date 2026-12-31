class_name PaperBall
extends Node2D

const SHADER: Shader = preload("res://source/asset/shader/paper_ball.gdshader")
const PAPER: Texture2D = preload("res://source/asset/ui/paper_bg.jpg")
const CRUNCH: AudioStream = preload("res://source/asset/sfx/paper/paper_crunch_01.ogg")
const FOLDS := Vector2i(16, 9)
const FOLD_JITTER := 0.32
const OUTLINE := 6.0
const SPIN := 2.6
const DROP_TIME := 0.375
const FPS := 8.0

@export var screen_copy: BackBufferCopy
@export var ball_size := 330.0

var _layers: Array[MeshInstance2D] = []
var _tween: Tween
var _area := Vector2.ZERO

func _ready() -> void:
	var sheet := _make_sheet()
	for outline: float in [OUTLINE, 0.0]:
		var material_copy := ShaderMaterial.new()
		material_copy.shader = SHADER
		material_copy.set_shader_parameter("paper", PAPER)
		material_copy.set_shader_parameter("ink", SketchStyle.INK)
		material_copy.set_shader_parameter("ball_size", ball_size)
		material_copy.set_shader_parameter("outline", outline)
		var layer := MeshInstance2D.new()
		layer.mesh = sheet
		layer.material = material_copy
		add_child(layer)
		_layers.append(layer)
	_warm_up()

func throw_in(time: float) -> void:
	_begin(0.0)
	await _play(time, _set_flight.bind(-1.0))

func unfold(time: float) -> void:
	_begin(0.0)
	Sfx.play(self, CRUNCH, 1.3)
	await _play(time, _set_open)

func crumple(time: float) -> void:
	_begin(1.0)
	Sfx.play(self, CRUNCH)
	await _play(time, func(progress: float) -> void: _set_open(1.0 - progress))

func throw_away() -> void:
	_begin(0.0)
	await _play(DROP_TIME, func(progress: float) -> void: _set_flight(1.0 - progress, 1.0))
	hide_paper()

func hide_paper() -> void:
	visible = false
	screen_copy.visible = false

func _play(time: float, pose: Callable) -> void:
	var frames := maxi(roundi(time * FPS), 1)
	_tween = create_tween()
	for frame in frames + 1:
		_tween.tween_callback(func() -> void:
			pose.call(float(frame) / frames)
			_wiggle())
		if frame < frames:
			_tween.tween_interval(time / frames)
	await _tween.finished

func _set_flight(progress: float, side: float) -> void:
	position.y = lerpf(_area.y + ball_size, _area.y * 0.5, ease(progress, 0.4))
	rotation = SPIN * side * (1.0 - progress)

func _wiggle() -> void:
	var turn := randf() * TAU
	for layer in _layers:
		(layer.material as ShaderMaterial).set_shader_parameter("wiggle", turn)

func _begin(open: float) -> void:
	if _tween:
		_tween.kill()
	_fit_screen()
	_set_open(open)
	position = _area * 0.5
	rotation = 0.0
	scale = Vector2.ONE
	visible = true
	screen_copy.visible = true

func _fit_screen() -> void:
	var parent := get_parent() as Control
	_area = parent.size
	var place := parent.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, _area)
	var screen := get_viewport_rect().size
	for layer in _layers:
		var look := layer.material as ShaderMaterial
		look.set_shader_parameter("sheet_size", _area)
		look.set_shader_parameter("screen_rect", Vector4(place.position.x / screen.x, place.position.y / screen.y, place.size.x / screen.x, place.size.y / screen.y))

func _set_open(value: float) -> void:
	for layer in _layers:
		(layer.material as ShaderMaterial).set_shader_parameter("open", value)

func _warm_up() -> void:
	_begin(0.0)
	scale = Vector2.ONE * 0.001
	for frame in 2:
		await get_tree().process_frame
	if scale.x < 0.01:
		hide_paper()

func _make_sheet() -> ArrayMesh:
	var random := RandomNumberGenerator.new()
	random.seed = 7
	var points: Array[Vector2] = []
	var folds: Array[Color] = []
	for y in FOLDS.y + 1:
		for x in FOLDS.x + 1:
			var cell := Vector2(x, y)
			if x > 0 and x < FOLDS.x:
				cell.x += random.randf_range(-FOLD_JITTER, FOLD_JITTER)
			if y > 0 and y < FOLDS.y:
				cell.y += random.randf_range(-FOLD_JITTER, FOLD_JITTER)
			var point := cell / Vector2(FOLDS) - Vector2.ONE * 0.5
			var ball := point * 1.1 + Vector2.from_angle(random.randf() * TAU) * random.randf_range(0.1, 0.45)
			var turn := ball.angle()
			ball = ball.limit_length(0.41 + 0.05 * sin(turn * 3.0 + 1.0) + 0.04 * sin(turn * 5.0))
			points.append(point)
			folds.append(Color(ball.x + 0.5, ball.y + 0.5, clampf(point.length() * 0.9 + random.randf_range(0.0, 0.35), 0.0, 1.0)))
	var triangles: Array[Vector3i] = []
	for y in FOLDS.y:
		for x in FOLDS.x:
			var i := y * (FOLDS.x + 1) + x
			var below := i + FOLDS.x + 1
			if random.randf() < 0.5:
				triangles.append_array([Vector3i(i, i + 1, below), Vector3i(i + 1, below + 1, below)])
			else:
				triangles.append_array([Vector3i(i, i + 1, below + 1), Vector3i(i, below + 1, below)])
	var vertices := PackedVector2Array()
	var colors := PackedColorArray()
	for triangle in triangles:
		var shade := random.randf()
		for corner in 3:
			vertices.append(points[triangle[corner]])
			colors.append(Color(folds[triangle[corner]], shade))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_COLOR] = colors
	var sheet := ArrayMesh.new()
	sheet.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return sheet
