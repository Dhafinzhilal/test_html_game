extends MicroGameBase

const START: AudioStream = preload("res://source/asset/sfx/click/click_03.ogg")
const DONE: AudioStream = preload("res://source/asset/sfx/coins/coins_01.ogg")

@export var hold_time := 1.2
@export var button_radius := 120.0
@export var drain_speed := 2.5

var _button: SketchShape
var _holding := false
var _progress := 0.0

func _on_start() -> void:
	_button = SketchShape.new()
	_button.radius = button_radius
	_button.fill_color = Color(0.78, 0.9, 0.98)
	_button.position = size * 0.5
	add_child(_button)
	var label := SketchStyle.label("HOLD", 56, SketchStyle.TEXT, 8, SketchStyle.PAPER)
	label.position = Vector2(-80.0, -40.0)
	label.size = Vector2(160.0, 80.0)
	_button.add_child(label)

func _input(event: InputEvent) -> void:
	if PointerInput.is_press(event) and _button.contains_global(PointerInput.position(event)):
		_holding = true
		Sfx.play(self, START)
	elif PointerInput.is_release(event):
		_holding = false

func _process(delta: float) -> void:
	if is_done():
		return
	if _holding:
		_progress += delta * speed_scale / hold_time
	else:
		_progress = maxf(_progress - delta * drain_speed, 0.0)
	_button.scale = Vector2.ONE * (1.0 + _progress * 0.15)
	queue_redraw()
	if _progress >= 1.0:
		_button.fill_color = SketchStyle.GREEN
		Sfx.play(self, DONE)
		win()

func _draw() -> void:
	if _button == null or _progress <= 0.0:
		return
	var radius := button_radius + 34.0
	draw_arc(_button.position, radius, -PI * 0.5, -PI * 0.5 + TAU * _progress, 48, SketchStyle.GREEN, 18.0, true)
