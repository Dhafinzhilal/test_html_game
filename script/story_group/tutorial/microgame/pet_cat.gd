extends MicroGameBase

const PURR: AudioStream = preload("res://source/asset/sfx/squeak/squeak_01.ogg")
const HAPPY: AudioStream = preload("res://source/asset/sfx/pop/pop_02.ogg")
const HEARTS: Texture2D = preload("res://source/asset/ui/hearts.png")
const FULL_HEART := Rect2(58.0, 0.0, 140.0, 128.0)
const HEART_STEPS := 5

@export var rub_length := 2600.0
@export var rub_length_step := 500.0
@export var head_radius := 250.0

var _cat: CatPortrait
var _paw: PresetSprite
var _head := Vector2.ZERO
var _rubbed := 0.0
var _hearts := 0
var _touched := false
var _clock := 0.0

func _on_start() -> void:
	_cat = CatPortrait.new("eyes_4", "mouth_7")
	_cat.position = Vector2(size.x * 0.5, 470.0)
	_cat.scale = Vector2.ONE * 2.3
	add_child(_cat)
	_head = _cat.position + Vector2(0.0, -110.0)
	_paw = CatPortrait.make_hand("hand_right", true)
	_paw.scale = Vector2.ONE * 3.0
	_paw.position = _head + Vector2(230.0, -110.0)
	add_child(_paw)

func _process(delta: float) -> void:
	_clock += delta
	if not _touched:
		_paw.position = _head + Vector2(sin(_clock * 5.0) * 170.0, -150.0)
	var lean := clampf((_paw.position.x - _head.x) / head_radius, -1.0, 1.0) * 0.1
	_cat.rotation = lerpf(_cat.rotation, lean, minf(delta * 12.0, 1.0))

func _input(event: InputEvent) -> void:
	var pressed := PointerInput.is_press(event)
	if is_done() or not (pressed or PointerInput.is_drag(event)):
		return
	_touched = true
	_paw.position = PointerInput.position(event)
	if pressed or _paw.position.distance_to(_head) > head_radius:
		return
	_rubbed += (event as InputEventMouseMotion).relative.length()
	_update_mood(_rubbed / (rub_length + rub_length_step * (appearance - 1)))

func _update_mood(mood: float) -> void:
	if mood * HEART_STEPS >= _hearts + 1.0:
		_hearts += 1
		_float_heart()
		Sfx.play(self, PURR, 0.9 + _hearts * 0.08)
	if mood >= 1.0:
		_cat.set_face("eyes_7", "mouth_5")
		Sfx.play(self, HAPPY)
		for i in HEART_STEPS:
			_float_heart()
		win()
	elif mood >= 0.5:
		_cat.set_face("eyes_2", "mouth_1")

func _float_heart() -> void:
	var heart := Sprite2D.new()
	heart.texture = HEARTS
	heart.region_enabled = true
	heart.region_rect = FULL_HEART
	heart.material = SketchStyle.SPRITE_MATERIAL
	heart.scale = Vector2.ZERO
	heart.position = _head + Vector2(randf_range(-330.0, 330.0), randf_range(-60.0, 60.0))
	add_child(heart)
	var tween := create_tween()
	tween.tween_property(heart, "scale", Vector2.ONE * randf_range(0.7, 1.1), 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(heart, "position:y", heart.position.y - 190.0, 0.9)
	tween.tween_property(heart, "modulate:a", 0.0, 0.2)
	tween.tween_callback(heart.queue_free)
