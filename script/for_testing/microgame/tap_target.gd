extends MicroGameBase

const HIT: AudioStream = preload("res://source/asset/sfx/click/click_01.ogg")
const DONE: AudioStream = preload("res://source/asset/sfx/coins/coins_01.ogg")

@export var taps_needed := 3
@export var target_radius := 80.0
@export var margin := 160.0

var _target: SketchShape
var _counter: Label
var _taps := 0

func _on_start() -> void:
	_target = SketchShape.new()
	_target.radius = target_radius
	add_child(_target)
	_counter = SketchStyle.label("0 / %d" % taps_needed, 48, SketchStyle.TEXT, 8, SketchStyle.PAPER)
	_counter.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_counter.offset_top = 70.0
	add_child(_counter)
	_move_target()

func _input(event: InputEvent) -> void:
	if not PointerInput.is_press(event):
		return
	if _target.contains_global(PointerInput.position(event)):
		_hit()

func _hit() -> void:
	_taps += 1
	_counter.text = "%d / %d" % [_taps, taps_needed]
	if _taps >= taps_needed:
		_target.fill_color = SketchStyle.GREEN
		Sfx.play(self, DONE)
		win()
		return
	Sfx.play(self, HIT, 1.0 + _taps * 0.1)
	_target.scale = Vector2.ONE * 1.35
	create_tween().tween_property(_target, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_move_target()

func _move_target() -> void:
	var previous := _target.position
	var next := previous
	for attempt in 8:
		next = Vector2(randf_range(margin, size.x - margin), randf_range(margin, size.y - margin))
		if next.distance_to(previous) > target_radius * 2.5:
			break
	_target.position = next
