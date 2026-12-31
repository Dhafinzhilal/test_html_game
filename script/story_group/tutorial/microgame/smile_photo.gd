extends MicroGameBase

const TICK: AudioStream = preload("res://source/asset/sfx/click/tongue_click_01.ogg")
const CUE: AudioStream = preload("res://source/asset/sfx/pop/pop_02.ogg")
const POLAROID_SIZE := Vector2(330.0, 470.0)
const POLAROID_WINDOW := Rect2(-120.0, -195.0, 240.0, 190.0)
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

func _on_start() -> void:
	_cat = CatPortrait.new("eyes_4", "mouth_7")
	_cat.position = Vector2(size.x * 0.5, 450.0)
	_cat.scale = Vector2.ONE * 1.9
	add_child(_cat)
	_add_frame(Vector2(size.x * 0.5, 440.0))
	_sign = SketchShape.make(SketchShape.Kind.RECT, Vector2(460.0, 110.0), SketchStyle.WHITE)
	_sign.position = Vector2(size.x * 0.5, 130.0)
	add_child(_sign)
	_word = SketchStyle.label("", 64, SketchStyle.INK)
	_word.size = Vector2(460.0, 110.0)
	_word.position = _sign.position - _word.size * 0.5
	add_child(_word)
	_run_words()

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
	_add_picture(camera_art, 110.0, center + reach * Vector2(0.72, 0.9))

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
		tween.tween_callback(_show_word.bind(words[i], SketchStyle.WHITE, TICK))
		tween.tween_interval(randf_range(decoy_time.x, decoy_time.y))
	tween.tween_callback(_show_word.bind("SMILE!", SketchStyle.GREEN, CUE))
	tween.tween_property(self, "_can_smile", true, 0.0)
	tween.tween_interval(smile_time)
	tween.tween_callback(_miss)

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
	_take_photo("eyes_7", "mouth_5")
	win()

func _miss() -> void:
	if is_done():
		return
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
	polaroid.scale = Vector2.ONE * 1.25
	var tween := create_tween()
	tween.tween_property(polaroid, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)

func _take_photo(eyes: String, mouth: String) -> void:
	Sfx.play(self, SHUTTER)
	_cat.set_face(eyes, mouth)
	if polaroid_art:
		_show_polaroid(eyes, mouth)
	var flash := ColorRect.new()
	flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(flash)
	flash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	create_tween().tween_property(flash, "modulate:a", 0.0, 0.35)
