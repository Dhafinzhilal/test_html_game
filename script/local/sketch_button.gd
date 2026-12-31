class_name SketchButton
extends Button

const CLICK: AudioStream = preload("res://source/asset/sfx/pop/pop_01.ogg")
const STYLES: Array[StringName] = [&"normal", &"hover", &"pressed", &"hover_pressed", &"disabled", &"focus"]
const HOVER_SCALE := 1.06
const PRESS_SCALE := 0.94
const SCALE_TIME := 0.1
const OUTLINE_WIDTH := 10.0

@export var fill_color := SketchStyle.WHITE
@export var art: Texture2D

var _shape: SketchShape
var _tween: Tween

func _ready() -> void:
	for style in STYLES:
		add_theme_stylebox_override(style, StyleBoxEmpty.new())
	material = SketchStyle.MATERIAL
	_shape = SketchShape.make(SketchShape.Kind.RECT, size, fill_color, art)
	_shape.show_behind_parent = true
	add_child(_shape, false, INTERNAL_MODE_FRONT)
	resized.connect(_fit)
	_fit()
	for change in [mouse_entered, mouse_exited, focus_entered, focus_exited, button_up]:
		change.connect(_relax)
	button_down.connect(_press)

func _fit() -> void:
	pivot_offset = size * 0.5
	_shape.position = size * 0.5
	_shape.half_size = (size - Vector2.ONE * OUTLINE_WIDTH) * 0.5
	_shape.outline_width = OUTLINE_WIDTH

func _press() -> void:
	Sfx.play(self, CLICK)
	_scale_to(PRESS_SCALE)

func _relax() -> void:
	_scale_to(HOVER_SCALE if is_hovered() or has_focus(true) else 1.0)

func _scale_to(target: float) -> void:
	if not is_inside_tree():
		return
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(self, "scale", Vector2.ONE * target, SCALE_TIME)
