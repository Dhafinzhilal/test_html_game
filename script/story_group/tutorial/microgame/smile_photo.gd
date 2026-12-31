extends MicroGameBase

const TICK: AudioStream = preload("res://source/asset/sfx/click/tongue_click_01.ogg")
const CUE: AudioStream = preload("res://source/asset/sfx/pop/pop_02.ogg")
const POLAROID_SIZE := Vector2(330.0, 470.0)
const POLAROID_WINDOW := Rect2(-120.0, -195.0, 240.0, 190.0)
const HANDS: AtlasPreset = preload("res://source/data/character/hands_preset.tres")
const SIGN_SIZE := Vector2(580.0, 130.0)
const SHADE := Color(0.05, 0.08, 0.14, 0.5)
const SHUTTER: AudioStream = preload("res://source/asset/sfx/lighter/cigarette_lighter_01.ogg")

@export var decoys: Array[String] = ["READY...", "WAIT...", "SMELL!", "NOT YET..."]
@export var decoy_count := Vector2i(1, 3)
@export var decoy_time := Vector2(0.6, 1.0)
@export var smile_time := 1.1

@export_group("Art")
@export var corner_art: Texture2D
@export var corner_size := 110.0
@export var point_art: Texture2D
@export var camera_art: Texture2D
@export var polaroid_art: Texture2D
@export var frame_size := Vector2(760.0, 460.0)

var _cat: CatPortrait
var _sign: SketchShape
var _word: Label
var _can_smile := false
var _won_photo := false
var _hands: Array[PresetSprite] = []
var _clock := 0.0
var _camera: SketchShape

func _on_start() -> void:
	_cat = CatPortrait.new("eyes_4", "mouth_7")
	_cat.position = Vector2(size.x * 0.5, 450.0)
	_cat.scale = Vector2.ONE * 1.9
	add_child(_cat)
	_hands = _add_hands(_cat)
	_add_shade(Vector2(size.x * 0.5, 440.0))
	_add_frame(Vector2(size.x * 0.5, 440.0))
	_sign = SketchShape.make(SketchShape.Kind.RECT, SIGN_SIZE, Color.WHITE)
	_sign.scribble = false
	_sign.position = Vector2(size.x * 0.5, 125.0)
	add_child(_sign)
	_word = SketchStyle.label("", 84, SketchStyle.INK)
	_word.size = SIGN_SIZE
	_word.pivot_offset = SIGN_SIZE * 0.5
	_word.position = _sign.position - _word.size * 0.5
	add_child(_word)
	_run_words()

func _process(delta: float) -> void:
	_clock += delta
	if is_done():
		return
	var breath := sin(_clock * (14.0 if _can_smile else 4.0))
	_cat.scale = Vector2(1.9 - breath * 0.02, 1.9 + breath * 0.035)
	_cat.rotation = sin(_clock * 2.0) * 0.03
	if _can_smile:
		_word.scale = Vector2.ONE * (1.06 + breath * 0.07)

func _add_hands(cat: CatPortrait) -> Array[PresetSprite]:
	var hands: Array[PresetSprite] = []
	for part: String in ["hand_left", "hand_right"]:
		var hand := PresetSprite.new()
		hand.material = SketchStyle.SPRITE_MATERIAL
		hand.preset = HANDS
		hand.part = part
		hand.hide()
		cat.add_child(hand)
		hands.append(hand)
	return hands

func _raise_hands(hands: Array[PresetSprite]) -> void:
	for i in hands.size():
		var side := -1.0 if i == 0 else 1.0
		var hand := hands[i]
		hand.show()
		hand.position = Vector2(side * 78.0, 30.0)
		hand.create_tween().tween_property(hand, "position:y", -38.0, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _add_shade(center: Vector2) -> void:
	var hole := Rect2(center - frame_size * 0.5, frame_size)
	_add_shade_part(Rect2(0.0, 0.0, size.x, hole.position.y))
	_add_shade_part(Rect2(0.0, hole.end.y, size.x, size.y - hole.end.y))
	_add_shade_part(Rect2(0.0, hole.position.y, hole.position.x, hole.size.y))
	_add_shade_part(Rect2(hole.end.x, hole.position.y, size.x - hole.end.x, hole.size.y))

func _add_shade_part(area: Rect2) -> void:
	var part := ColorRect.new()
	part.color = SHADE
	part.mouse_filter = Control.MOUSE_FILTER_IGNORE
	part.position = area.position
	part.size = area.size
	add_child(part)

func _add_frame(center: Vector2) -> void:
	if corner_art == null:
		var frame := SketchShape.make(SketchShape.Kind.RECT, frame_size, Color.TRANSPARENT)
		frame.position = center
		frame.scribble = false
		add_child(frame)
		return
	var reach := (frame_size - Vector2.ONE * corner_size) * 0.5
	for side: Vector2 in [Vector2(-1.0, -1.0), Vector2(1.0, -1.0), Vector2(-1.0, 1.0), Vector2(1.0, 1.0)]:
		_add_picture(corner_art, corner_size, center + reach * side).scale = -side
	_add_picture(point_art, 50.0, center - Vector2(0.0, 44.0))
	_camera = _add_picture(camera_art, 110.0, center + reach * Vector2(0.72, 0.9))

func _add_picture(art: Texture2D, width: float, at: Vector2) -> SketchShape:
	var picture := SketchShape.make(SketchShape.Kind.RECT, Vector2.ONE * width, Color.WHITE, art)
	picture.position = at
	picture.visible = art != null
	add_child(picture)
	return picture

func _run_words() -> void:
	var words := decoys.duplicate()
	words.shuffle()
	var tween := create_tween()
	for i in randi_range(decoy_count.x, decoy_count.y):
		tween.tween_callback(_show_word.bind(words[i], Color.WHITE, TICK))
		tween.tween_interval(randf_range(decoy_time.x, decoy_time.y))
	tween.tween_callback(_show_word.bind("SMILE!", SketchStyle.GREEN, CUE))
	tween.tween_callback(_pose)
	tween.tween_property(self, "_can_smile", true, 0.0)
	tween.tween_interval(smile_time)
	tween.tween_callback(_miss)

func _pose() -> void:
	if is_done():
		return
	_cat.set_face("eyes_7", "mouth_5")
	_raise_hands(_hands)

func _show_word(text: String, color: Color, sound: AudioStream) -> void:
	if is_done():
		return
	_word.text = text
	_sign.fill_color = color
	_sign.scale = Vector2.ONE * 1.15
	create_tween().tween_property(_sign, "scale", Vector2.ONE, 0.12)
	Sfx.play(self, sound)

func _input(event: InputEvent) -> void:
	if not PointerInput.is_press(event):
		return
	if not _can_smile:
		_miss()
		return
	_won_photo = true
	_take_photo("eyes_7", "mouth_5")
	win()

func _show_result(text: String, color: Color) -> void:
	_word.text = text
	_word.scale = Vector2.ONE
	_sign.fill_color = color

func _miss() -> void:
	if is_done():
		return
	_show_result("TOO LATE!" if _can_smile else "TOO EARLY!", SketchStyle.RED)
	_take_photo("eyes_8", "mouth_6")
	lose()

func _show_polaroid(eyes: String, mouth: String) -> void:
	_cat.hide()
	var polaroid := SketchShape.make(SketchShape.Kind.RECT, POLAROID_SIZE, Color.WHITE, polaroid_art)
	polaroid.position = Vector2(size.x * 0.5, 428.0)
	add_child(polaroid)
	var window := Control.new()
	window.clip_contents = true
	window.mouse_filter = Control.MOUSE_FILTER_IGNORE
	window.position = POLAROID_WINDOW.position
	window.size = POLAROID_WINDOW.size
	polaroid.add_child(window)
	var cat := CatPortrait.new(eyes, mouth)
	cat.position = POLAROID_WINDOW.size * 0.5 + Vector2(0.0, 60.0)
	cat.scale = Vector2.ONE * 1.2
	window.add_child(cat)
	if _won_photo:
		var player := CatPortrait.make_player()
		player.position = cat.position + Vector2(-72.0, 20.0)
		player.scale = Vector2.ONE * 0.85
		player.rotation = 0.2
		window.add_child(player)
		_raise_hands(_add_hands(cat))
	polaroid.scale = Vector2.ONE * 1.35
	polaroid.rotation = -0.3
	var tween := create_tween()
	tween.tween_property(polaroid, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(polaroid, "rotation", 0.05 if _won_photo else -0.12, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _press_camera() -> void:
	if _camera == null:
		return
	var paw := CatPortrait.make_hand("hand_right", true)
	paw.scale = Vector2.ONE * 2.6
	paw.position = _camera.position + Vector2(60.0, 220.0)
	add_child(paw)
	create_tween().tween_property(paw, "position", _camera.position + Vector2(20.0, 60.0), 0.1)

func _take_photo(eyes: String, mouth: String) -> void:
	Sfx.play(self, SHUTTER)
	_press_camera()
	_cat.set_face(eyes, mouth)
	if polaroid_art:
		_show_polaroid(eyes, mouth)
	var flash := ColorRect.new()
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(flash)
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	create_tween().tween_property(flash, "modulate:a", 0.0, 0.35)
