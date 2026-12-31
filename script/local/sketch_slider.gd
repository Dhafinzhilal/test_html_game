class_name SketchSlider
extends Control

signal changed(value: float)
signal settled(value: float)

const KNOB_SIZE := 68.0
const TRACK_WIDTH := 16.0
const KEY_STEP := 0.1
const TRACK_COLOR := Color(0.1, 0.18, 0.3, 0.2)

@export var fill_color := SketchStyle.YELLOW
@export var knob_art: Texture2D

var value := 1.0:
	set(new_value):
		value = clampf(new_value, 0.0, 1.0)
		_refresh()

var _track: Line2D
var _filled: Line2D
var _knob: SketchShape

func _ready() -> void:
	_track = SketchStyle.line(TRACK_COLOR, TRACK_WIDTH)
	_filled = SketchStyle.line(SketchStyle.OUTLINE, TRACK_WIDTH)
	_knob = SketchShape.make(SketchShape.Kind.CIRCLE, Vector2.ONE * KNOB_SIZE, fill_color, knob_art)
	for part in [_track, _filled, _knob]:
		add_child(part, false, INTERNAL_MODE_FRONT)
	resized.connect(_refresh)
	_refresh()

func _gui_input(event: InputEvent) -> void:
	if PointerInput.is_press(event) or PointerInput.is_drag(event):
		_change((PointerInput.position(event).x - KNOB_SIZE * 0.5) / (size.x - KNOB_SIZE))
	elif PointerInput.is_release(event):
		settled.emit(value)
	elif event.is_action_pressed(&"ui_left", true) or event.is_action_pressed(&"ui_right", true):
		_change(value + KEY_STEP * Input.get_axis(&"ui_left", &"ui_right"))
		settled.emit(value)

func _change(new_value: float) -> void:
	accept_event()
	value = new_value
	changed.emit(value)

func _refresh() -> void:
	if _knob == null:
		return
	var start := Vector2(KNOB_SIZE, size.y) * 0.5
	var end := Vector2(size.x - KNOB_SIZE * 0.5, start.y)
	_knob.position = start.lerp(end, value)
	_track.points = [start, end]
	_filled.points = [start, _knob.position]
	_filled.visible = value > 0.0
