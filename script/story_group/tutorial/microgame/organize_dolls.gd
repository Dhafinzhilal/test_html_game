extends MicroGameBase

const GRAB: AudioStream = preload("res://source/asset/sfx/click/finger_click_01.ogg")
const PLACE: AudioStream = preload("res://source/asset/sfx/wood/something_on_wood_01.ogg")
const WRONG: AudioStream = preload("res://source/asset/sfx/squeak/squeak_01.ogg")
const KINDS := [SketchShape.Kind.STAR, SketchShape.Kind.CIRCLE, SketchShape.Kind.RECT]
const COLORS := [SketchStyle.YELLOW, Color(0.95, 0.55, 0.65), Color(0.55, 0.82, 0.5)]

@export var first_count := 3
@export var most_count := 6
@export var doll_size := 120.0
@export var grab_radius := 90.0
@export var shelf_size := Vector2(320.0, 230.0)

@export_group("Art")
@export var doll_arts: Array[Texture2D] = []
@export var shelf_arts: Array[Texture2D] = []

var _shelves: Array[SketchShape] = []
var _stored: Array[int] = [0, 0, 0]
var _dolls := {}
var _homes := {}
var _held: SketchShape

func _on_start() -> void:
	for type in KINDS.size():
		_add_shelf(type)
	var count := grow_count(first_count, most_count)
	var types := range(count)
	types.shuffle()
	for i in count:
		var doll := _add_doll(types[i] % KINDS.size(), doll_size)
		doll.position = Vector2(size.x * 0.5 + (i - (count - 1) * 0.5) * 180.0, size.y - 150.0)
		_dolls[doll] = types[i] % KINDS.size()
		_homes[doll] = doll.position

func _add_shelf(type: int) -> void:
	var shelf := SketchShape.make(SketchShape.Kind.RECT, shelf_size, Color(0.9, 0.78, 0.62), pick_art(shelf_arts, type))
	shelf.position = Vector2(size.x * 0.5 + (type - 1) * (shelf_size.x + 30.0), 250.0)
	add_child(shelf)
	_shelves.append(shelf)
	if shelf.texture == null:
		var sign := _add_doll(type, 90.0)
		sign.position = shelf.position - Vector2(0.0, shelf_size.y * 0.5)

func _add_doll(type: int, width: float) -> SketchShape:
	var doll := SketchShape.make(KINDS[type], Vector2.ONE * width, COLORS[type], pick_art(doll_arts, type))
	add_child(doll)
	return doll

func _input(event: InputEvent) -> void:
	if PointerInput.is_press(event):
		_grab(PointerInput.position(event))
	elif PointerInput.is_drag(event) and _held:
		_held.position = PointerInput.position(event)
	elif PointerInput.is_release(event) and _held:
		_release()

func _grab(point: Vector2) -> void:
	_held = null
	var nearest := grab_radius
	for doll: SketchShape in _dolls:
		var distance := doll.position.distance_to(point)
		if distance <= nearest:
			nearest = distance
			_held = doll
	if _held:
		Sfx.play(self, GRAB)
		_held.move_to_front()
		_held.scale = Vector2.ONE * 1.15

func _release() -> void:
	var doll := _held
	var type: int = _dolls[doll]
	_held = null
	doll.scale = Vector2.ONE
	for i in _shelves.size():
		if _shelves[i].contains_global(doll.position):
			if i == type:
				_store(doll, type)
				return
			Sfx.play(self, WRONG)
	create_tween().tween_property(doll, "position", _homes[doll], 0.15)

func _store(doll: SketchShape, type: int) -> void:
	Sfx.play(self, PLACE)
	var place := Vector2(-70.0 + _stored[type] * 140.0, shelf_size.y * 0.5 - doll_size * 0.5 - 14.0)
	_stored[type] += 1
	_dolls.erase(doll)
	create_tween().tween_property(doll, "position", _shelves[type].position + place, 0.1)
	if _dolls.is_empty():
		win()
