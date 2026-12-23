extends MicroGameBase

const OOPS: AudioStream = preload("res://source/asset/sfx/squeak/squeak_01.ogg")

var _button: SketchShape
var _label: Label

func _on_start() -> void:
	_button = SketchShape.new()
	_button.kind = SketchShape.Kind.RECT
	_button.half_size = Vector2(230.0, 120.0)
	_button.fill_color = SketchStyle.RED
	_button.outline_color = Color(0.6, 0.18, 0.18)
	_button.position = size * 0.5
	add_child(_button)
	_label = SketchStyle.label("PRESS ME", 64, Color.WHITE, 10, Color(0.6, 0.18, 0.18))
	_label.size = Vector2(460.0, 120.0)
	_label.position = size * 0.5 - _label.size * 0.5
	add_child(_label)
	var tween := create_tween().set_loops()
	tween.tween_property(_button, "rotation", 0.06, 0.12)
	tween.tween_property(_button, "rotation", -0.06, 0.12)

func _input(event: InputEvent) -> void:
	if PointerInput.is_press(event):
		Sfx.play(self, OOPS)
		lose()
