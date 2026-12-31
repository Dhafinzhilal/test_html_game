extends MicroGameBase

const GRAB: AudioStream = preload("res://source/asset/sfx/click/finger_click_01.ogg")
const PLACE: AudioStream = preload("res://source/asset/sfx/wood/something_on_wood_01.ogg")
const WRONG: AudioStream = preload("res://source/asset/sfx/squeak/squeak_01.ogg")
const KINDS := [SketchShape.Kind.STAR, SketchShape.Kind.CIRCLE, SketchShape.Kind.RECT]
const WOOD := Color(0.8, 0.58, 0.36)
const WOOD_DARK := Color(0.5, 0.32, 0.18)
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
var _skins: Array[SketchShape] = []
var _signs: Array[SketchShape] = []
var _shadow: Polygon2D
var _clock := 0.0

func _on_start() -> void:
	for type in KINDS.size():
		_add_shelf(type)
	_add_shadow()
	var count := grow_count(first_count, most_count)
	var types := range(count)
	types.shuffle()
	for i in count:
		var doll := _add_doll(types[i] % KINDS.size(), doll_size)
		doll.position = Vector2(size.x * 0.5 + (i - (count - 1) * 0.5) * 180.0, size.y - 150.0)
		_dolls[doll] = types[i] % KINDS.size()
		_homes[doll] = doll.position

func _add_shelf(type: int) -> void:
	var shelf := SketchShape.make(SketchShape.Kind.RECT, shelf_size, Color.TRANSPARENT)
	shelf.outline_color = Color.TRANSPARENT
	shelf.scribble = false
	shelf.position = Vector2(size.x * 0.5 + (type - 1) * (shelf_size.x + 30.0), 250.0)
	add_child(shelf)
	_shelves.append(shelf)
	var skin := SketchShape.make(SketchShape.Kind.RECT, shelf_size, WOOD, pick_art(shelf_arts, type))
	skin.outline_color = WOOD_DARK
	skin.scribble_base = 0.85
	shelf.add_child(skin)
	_skins.append(skin)
	if skin.texture:
		return
	for side: float in [-0.17, 0.17]:
		var groove := SketchStyle.line(Color(WOOD_DARK, 0.45), 5.0)
		groove.points = PackedVector2Array([Vector2(-shelf_size.x * 0.44, shelf_size.y * side), Vector2(shelf_size.x * 0.44, shelf_size.y * side)])
		skin.add_child(groove)
	var plank := SketchShape.make(SketchShape.Kind.RECT, Vector2(shelf_size.x + 24.0, 26.0), WOOD_DARK)
	plank.outline_color = WOOD_DARK
	plank.scribble_base = 1.0
	plank.position.y = shelf_size.y * 0.5
	skin.add_child(plank)
	var plaque := SketchShape.make(SketchShape.Kind.CIRCLE, Vector2.ONE * 136.0, SketchStyle.PAPER)
	plaque.outline_color = WOOD_DARK
	plaque.scribble = false
	plaque.position.y = -shelf_size.y * 0.5 + 20.0
	skin.add_child(plaque)
	var symbol := SketchShape.make(KINDS[type], Vector2.ONE * 96.0, COLORS[type], pick_art(doll_arts, type))
	plaque.add_child(symbol)
	_signs.append(plaque)

func _add_shadow() -> void:
	_shadow = Polygon2D.new()
	var points := PackedVector2Array()
	for i in 20:
		points.append(Vector2.from_angle(TAU * i / 20.0) * Vector2(0.5, 0.42) * doll_size)
	_shadow.polygon = points
	_shadow.color = Color(0.0, 0.0, 0.0, 0.3)
	_shadow.hide()
	add_child(_shadow)

func _process(delta: float) -> void:
	_clock += delta
	var hurry := get_time_ratio() < 0.3
	var index := 0
	for doll: SketchShape in _dolls:
		index += 1
		if doll == _held:
			doll.rotation = lerpf(doll.rotation, 0.0, minf(delta * 14.0, 1.0))
			continue
		var beat := _clock * (22.0 if hurry else 5.0) + index * 0.9
		doll.rotation = sin(beat) * (0.13 if hurry else 0.09)
		doll.scale = Vector2(1.0 - sin(beat * 2.0) * 0.03, 1.0 + sin(beat * 2.0) * 0.05)
	_shadow.visible = _held != null
	if _held:
		_shadow.position = _held.position + Vector2(16.0, 34.0)
	for i in _skins.size():
		var over: bool = _held != null and _shelves[i].contains_global(_held.position)
		var glow := Color.WHITE
		if over:
			glow = Color(1.3, 1.3, 1.1) if _dolls[_held] == i else Color(1.0, 0.72, 0.68)
		_skins[i].modulate = _skins[i].modulate.lerp(glow, minf(delta * 16.0, 1.0))
		if i < _signs.size():
			var wanted: bool = _held != null and _dolls[_held] == i
			var grow := 1.12 + sin(_clock * 12.0) * 0.06 if wanted else 1.0
			_signs[i].scale = _signs[i].scale.lerp(Vector2.ONE * grow, minf(delta * 16.0, 1.0))

func _shake_shelf(type: int) -> void:
	var skin := _skins[type]
	var tween := skin.create_tween()
	for side: float in [16.0, -14.0, 9.0, -5.0, 0.0]:
		tween.tween_property(skin, "position:x", side, 0.05)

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
		_shadow.move_to_front()
		_held.move_to_front()
		_held.scale = Vector2.ONE * 1.25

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
			_shake_shelf(i)
	create_tween().tween_property(doll, "position", _homes[doll], 0.15)

func _store(doll: SketchShape, type: int) -> void:
	Sfx.play(self, PLACE)
	var place := Vector2(-70.0 + _stored[type] * 140.0, shelf_size.y * 0.5 - doll_size * 0.5 - 14.0)
	_stored[type] += 1
	_dolls.erase(doll)
	create_tween().tween_property(doll, "position", _shelves[type].position + place, 0.1)
	_bounce(doll)
	if _dolls.is_empty():
		win()
		for i in _signs.size():
			_cheer(_signs[i], i * 0.07)

func _bounce(doll: SketchShape) -> void:
	doll.rotation = 0.0
	var tween := doll.create_tween()
	tween.tween_interval(0.1)
	tween.tween_property(doll, "scale", Vector2(1.3, 0.7), 0.06)
	tween.tween_property(doll, "scale", Vector2(0.88, 1.15), 0.08)
	tween.tween_property(doll, "scale", Vector2.ONE, 0.1)

func _cheer(plaque: SketchShape, delay: float) -> void:
	var tween := plaque.create_tween()
	tween.tween_interval(delay)
	tween.tween_property(plaque, "rotation", TAU, 0.45).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
