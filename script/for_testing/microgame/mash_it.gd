extends MicroGameBase

const HIT: AudioStream = preload("res://source/asset/sfx/click/click_03.ogg")
const DONE: AudioStream = preload("res://source/asset/sfx/coins/coins_01.ogg")

@export var presses_needed := 8

var _button: SketchShape
var _counter: Label
var _presses := 0

func _on_start() -> void:
	_button = SketchShape.new()
	_button.kind = SketchShape.Kind.STAR
	_button.radius = 140.0
	_button.position = size * 0.5
	add_child(_button)
	_counter = SketchStyle.label("0 / %d" % presses_needed, 64, SketchStyle.TEXT, 10, SketchStyle.PAPER)
	_counter.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_counter.offset_top = 70.0
	add_child(_counter)

func _input(event: InputEvent) -> void:
	if not PointerInput.is_press(event):
		return
	_presses += 1
	_counter.text = "%d / %d" % [_presses, presses_needed]
	_button.scale = Vector2.ONE * 1.3
	_button.rotation = randf_range(-0.2, 0.2)
	create_tween().tween_property(_button, "scale", Vector2.ONE, 0.12)
	if _presses >= presses_needed:
		_button.fill_color = SketchStyle.GREEN
		Sfx.play(self, DONE)
		win()
	else:
		Sfx.play(self, HIT, 0.9 + _presses * 0.06)
