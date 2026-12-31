extends MicroGameBase

const OPEN: AudioStream = preload("res://source/asset/sfx/keys/keys_01.ogg")
const SHOW: AudioStream = preload("res://source/asset/sfx/paper/rip_01.ogg")
const KINDS := [SketchShape.Kind.STAR, SketchShape.Kind.CIRCLE, SketchShape.Kind.RECT]
const COLORS := [SketchStyle.YELLOW, Color(0.95, 0.5, 0.5), Color(0.5, 0.75, 0.95)]
const DOOR_SIZE := Vector2(210.0, 340.0)
const DOOR_COLOR := Color(0.9, 0.78, 0.62)

@export var first_count := 3
@export var most_count := 5
@export var hint_time := 2.2

@export_group("Art")
@export var note_art: Texture2D
@export var door_art: Texture2D
@export var symbol_arts: Array[Texture2D] = []

var _route: Array[int] = []
var _doors := {}
var _note: SketchShape
var _step := 0

func _on_start() -> void:
	for i in grow_count(first_count, most_count):
		var options := range(KINDS.size())
		if i > 0:
			options.erase(_route[-1])
		_route.append(options.pick_random())
	_show_note()

func _show_note() -> void:
	Sfx.play(self, SHOW)
	_note = SketchShape.make(SketchShape.Kind.RECT, Vector2(900.0, 440.0), SketchStyle.WHITE, note_art)
	_note.position = Vector2(size.x * 0.5, 360.0)
	_note.scribble = false
	add_child(_note)
	_add_note_text("MEET ME AFTER", 56, Vector2(0.0, -150.0))
	var spacing := minf(240.0, 860.0 / _route.size())
	for i in _route.size():
		var x := (i - (_route.size() - 1) * 0.5) * spacing
		var door := _make_door(_route[i])
		door.scale = Vector2.ONE * minf(0.62, spacing / 320.0)
		door.position = Vector2(x, 50.0)
		_note.add_child(door)
		if i > 0:
			_add_note_text(">", 72, Vector2(x - spacing * 0.5, 50.0))
	var tween := create_tween()
	tween.tween_interval(hint_time)
	tween.tween_property(_note, "scale", Vector2.ZERO, 0.15)
	tween.tween_callback(_show_doors)

func _add_note_text(text: String, font_size: int, center: Vector2) -> void:
	var label := SketchStyle.label(text, font_size)
	label.size = Vector2(700.0, 90.0)
	label.position = center - label.size * 0.5
	_note.add_child(label)

func _make_door(type: int) -> SketchShape:
	var door := SketchShape.make(SketchShape.Kind.RECT, DOOR_SIZE, DOOR_COLOR, door_art)
	var symbol := SketchShape.make(KINDS[type], Vector2.ONE * 130.0, COLORS[type], pick_art(symbol_arts, type))
	door.add_child(symbol)
	return door

func _show_doors() -> void:
	var types := range(KINDS.size())
	types.shuffle()
	for i in types.size():
		var door := _make_door(types[i])
		door.position = Vector2(size.x * 0.5 + (i - 1) * 320.0, 370.0)
		door.scale = Vector2.ZERO
		add_child(door)
		_doors[door] = types[i]
		create_tween().tween_property(door, "scale", Vector2.ONE, 0.15)

func _input(event: InputEvent) -> void:
	if not PointerInput.is_press(event):
		return
	for door: SketchShape in _doors:
		if door.contains_global(PointerInput.position(event)):
			_open(door)
			return

func _open(door: SketchShape) -> void:
	Sfx.play(self, OPEN)
	if _doors[door] != _route[_step]:
		create_tween().tween_property(door, "rotation", 0.15, 0.1)
		lose()
		return
	for other: SketchShape in _doors:
		var tween := create_tween()
		tween.tween_property(other, "scale", Vector2(0.0, 1.0) if other == door else Vector2.ZERO, 0.15)
		tween.tween_callback(other.queue_free)
	_doors.clear()
	_step += 1
	if _step < _route.size():
		create_tween().tween_callback(_show_doors).set_delay(0.15)
		return
	var friend := CatPortrait.new("eyes_7", "mouth_5")
	friend.position = Vector2(size.x * 0.5, 390.0)
	friend.scale = Vector2.ONE * 1.9
	add_child(friend)
	win()
