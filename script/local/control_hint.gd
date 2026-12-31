class_name ControlHint
extends Node2D

const HAND: Texture2D = preload("res://source/asset/character/hands.png")
const HAND_BACK: Texture2D = preload("res://source/asset/character/back/hands.png")
const HAND_REGION := Rect2(168, 72, 52, 52)
const HAND_SCALE := 1.7
const FONT_SIZE := 64
const OUTLINE := 18
const FPS := 8.0
const LOOP_TIME := 0.75
const TEXT_BOX := Vector2(520.0, 90.0)
const REACH := 46.0

const TEXTS := {
	MicroGameBase.Gesture.TAP: "TAP!",
	MicroGameBase.Gesture.DRAG: "HOLD & DRAG!",
	MicroGameBase.Gesture.SWIPE: "SWIPE!",
	MicroGameBase.Gesture.RUB: "HOLD & RUB!",
	MicroGameBase.Gesture.SHAKE: "HOLD & SHAKE!",
}

var _gesture := MicroGameBase.Gesture.TAP
var _hand := Node2D.new()
var _home := Vector2.ZERO
var _label: Label
var _time := 0.0

func _ready() -> void:
	for texture: Texture2D in [HAND_BACK, HAND]:
		var sprite := Sprite2D.new()
		sprite.texture = texture
		sprite.region_enabled = true
		sprite.region_rect = HAND_REGION
		sprite.material = CatPortrait.GRAY_BACK if texture == HAND_BACK else CatPortrait.GRAY_MATERIAL
		_hand.add_child(sprite)
	add_child(_hand)
	_label = SketchStyle.label("", FONT_SIZE, SketchStyle.INK, OUTLINE, Color.WHITE)
	_label.size = TEXT_BOX
	_label.position = Vector2(-TEXT_BOX.x * 0.5 + REACH, -TEXT_BOX.y * 0.5)
	add_child(_label)

func present(gesture: MicroGameBase.Gesture) -> void:
	_gesture = gesture
	_time = 0.0
	_label.text = TEXTS[gesture]
	var width := SketchStyle.FONT.get_string_size(_label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, FONT_SIZE).x
	_home = Vector2(-width * 0.5 - REACH * 1.2, 0.0)
	_pose(0.0)

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	_pose(fposmod(floorf(_time * FPS) / FPS, LOOP_TIME) / LOOP_TIME)

func _pose(progress: float) -> void:
	var offset := Vector2.ZERO
	var press := 1.0
	match _gesture:
		MicroGameBase.Gesture.TAP:
			press = 0.75 if progress < 0.4 else 1.0
		MicroGameBase.Gesture.DRAG:
			press = 0.85
			offset = Vector2(lerpf(-REACH, REACH, progress), 0.0)
		MicroGameBase.Gesture.SWIPE:
			offset = Vector2(lerpf(-REACH, REACH, minf(progress * 2.0, 1.0)), lerpf(REACH, -REACH, minf(progress * 2.0, 1.0)) * 0.5)
		MicroGameBase.Gesture.RUB:
			press = 0.85
			offset = Vector2(sin(progress * TAU) * REACH, cos(progress * TAU * 2.0) * REACH * 0.3)
		MicroGameBase.Gesture.SHAKE:
			press = 0.85
			offset = Vector2(sin(progress * TAU * 2.0) * REACH, 0.0)
	_hand.position = _home + offset
	_hand.scale = Vector2.ONE * HAND_SCALE * press
