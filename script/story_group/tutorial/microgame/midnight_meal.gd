extends MicroGameBase

enum Step { OPEN, NOODLE, STOVE_ON, EGG, CHOP, VEGGIE, ONION, STOVE_OFF }

const RIP: AudioStream = preload("res://source/asset/sfx/paper/rip_01.ogg")
const GRAB: AudioStream = preload("res://source/asset/sfx/click/finger_click_01.ogg")
const PLOP: AudioStream = preload("res://source/asset/sfx/pop/pop_01.ogg")
const KNOB: AudioStream = preload("res://source/asset/sfx/lighter/cigarette_lighter_01.ogg")
const CUT: AudioStream = preload("res://source/asset/sfx/knife/knife_01.ogg")
const BUBBLE: AudioStream = preload("res://source/asset/sfx/fizz/fizz_01.ogg")
const CALM: AudioStream = preload("res://source/asset/sfx/spoon/spoon_on_cup_01.ogg")
const EARLY: AudioStream = preload("res://source/asset/sfx/squeak/squeak_01.ogg")

const TEXTS := {
	Step.OPEN: "RIP IT OPEN!",
	Step.NOODLE: "ADD THE NOODLES!",
	Step.STOVE_ON: "STOVE ON!",
	Step.EGG: "ADD THE EGG!",
	Step.CHOP: "CHOP CHOP!",
	Step.VEGGIE: "ADD THE VEGGIES!",
	Step.ONION: "ADD FRIED ONION!",
	Step.STOVE_OFF: "OFF ON GREEN!",
}
const FOODS: Array[Step] = [Step.NOODLE, Step.EGG, Step.VEGGIE, Step.ONION]
const FOOD_COLORS := [Color(0.98, 0.85, 0.45), Color(1.0, 0.93, 0.85), Color(0.5, 0.8, 0.4), Color(0.75, 0.5, 0.3)]
const FOOD_BOXES := [Vector2(210.0, 210.0), Vector2(130.0, 130.0), Vector2(340.0, 175.0), Vector2(180.0, 180.0)]
const POT_WIDTHS := [230.0, 110.0, 110.0, 90.0]
const POT_SPOTS := [Vector2.ZERO, Vector2(-40.0, -30.0), Vector2(55.0, 30.0), Vector2(30.0, -65.0)]
const TEXT_DONE := "MIDNIGHT MEAL!"
const SOUP := Color(0.7, 0.88, 0.98)
const BURNT := Color(0.35, 0.28, 0.25)
const WOOD := [Color(0.8, 0.58, 0.38), Color(0.86, 0.65, 0.44)]
const WOOD_LINE := Color(0.5, 0.33, 0.2)
const PLANKS := 5
const CUT_GAP := 14.0
const GAUGE_BOX := Vector2(56.0, 400.0)

@export var cook_time := 13.0
@export_range(0.1, 0.95, 0.05) var ready_from := 0.6
@export var foam_every := Vector2(2.5, 4.0)
@export var foam_heat := 2.0
@export var rip_length := 260.0
@export var cuts_needed := 4
@export var grab_radius := 130.0

@export_group("Art")
@export var packet_art: Texture2D
@export var veggie_art: Texture2D
@export var food_arts: Array[Texture2D] = []
@export var pot_food_arts: Array[Texture2D] = []
@export var pot_art: Texture2D
@export var stove_art: Texture2D
@export var flame_art: Texture2D
@export var knob_art: Texture2D
@export var board_art: Texture2D
@export var foam_art: Texture2D
@export var meal_art: Texture2D
@export var table_art: Texture2D

var _step := Step.OPEN
var _label: Label
var _pot: SketchShape
var _soup: SketchShape
var _flame: SketchShape
var _knob: SketchShape
var _foam: SketchShape
var _marker: SketchShape
var _item: SketchShape
var _home := Vector2.ZERO
var _held := false
var _ripped := 0.0
var _cuts := 0
var _slices: Array[Sprite2D] = []
var _cooking := false
var _heat := 0.0
var _foam_wait := 0.0

func _on_start() -> void:
	var center := size * 0.5
	var stove := _add(SketchShape.make(SketchShape.Kind.RECT, Vector2(430.0, 500.0), Color(0.75, 0.78, 0.85), stove_art), center + Vector2(-250.0, 40.0))
	_flame = _add(SketchShape.make(SketchShape.Kind.CIRCLE, Vector2.ONE * 430.0, Color.WHITE, flame_art), stove.position + Vector2(0.0, -65.0))
	_flame.visible = false
	_pot = _add(SketchShape.make(SketchShape.Kind.CIRCLE, Vector2.ONE * 340.0, Color(0.6, 0.65, 0.75), pot_art), stove.position + Vector2(0.0, -65.0))
	_soup = SketchShape.make(SketchShape.Kind.CIRCLE, Vector2.ONE * 290.0, SOUP)
	_soup.visible = pot_art == null
	_pot.add_child(_soup)
	_foam = _add(SketchShape.make(SketchShape.Kind.CIRCLE, Vector2.ONE * 360.0, Color.WHITE, foam_art), _pot.position)
	_foam.visible = false
	var warning := SketchStyle.label("TAP!", 90, SketchStyle.RED)
	warning.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	warning.size = Vector2(300.0, 160.0)
	warning.position = -warning.size * 0.5
	_foam.add_child(warning)
	_knob = _add(SketchShape.make(SketchShape.Kind.CIRCLE, Vector2.ONE * 120.0, SketchStyle.WHITE, knob_art), stove.position + Vector2(0.0, 180.0))
	if knob_art == null:
		var line := SketchStyle.line(SketchStyle.INK, 16.0)
		line.points = [Vector2.ZERO, Vector2(0.0, -42.0)]
		_knob.add_child(line)
	_add_gauge(stove.position + Vector2(-270.0, 0.0))
	_home = center + Vector2(290.0, 50.0)
	_add(SketchShape.make(SketchShape.Kind.RECT, Vector2(480.0, 380.0), Color(0.9, 0.78, 0.62), board_art), _home)
	_label = SketchStyle.label("", 50, SketchStyle.WHITE, 14)
	_label.size = Vector2(760.0, 90.0)
	_label.position = Vector2(center.x - 380.0, 18.0)
	add_child(_label)
	_begin(Step.OPEN)

func _add(shape: SketchShape, at: Vector2) -> SketchShape:
	shape.position = at
	if shape.texture:
		shape.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	add_child(shape)
	return shape

func _add_gauge(at: Vector2) -> void:
	_add(SketchShape.make(SketchShape.Kind.RECT, GAUGE_BOX, SketchStyle.WHITE), at)
	var ready_height := GAUGE_BOX.y * (1.0 - ready_from)
	var zone := SketchShape.make(SketchShape.Kind.RECT, Vector2(GAUGE_BOX.x, ready_height), SketchStyle.GREEN)
	_add(zone, at + Vector2(0.0, (ready_height - GAUGE_BOX.y) * 0.5))
	_marker = _add(SketchShape.make(SketchShape.Kind.RECT, Vector2(90.0, 24.0), SketchStyle.RED), at + Vector2(0.0, GAUGE_BOX.y * 0.5))
	_marker.scribble = false

func _begin(step: Step) -> void:
	_step = step
	_held = false
	_label.text = TEXTS[step]
	if step == Step.OPEN:
		_put_item(Vector2(300.0, 260.0), SketchStyle.RED, packet_art)
	elif step == Step.CHOP:
		_put_item(FOOD_BOXES[2], FOOD_COLORS[2], veggie_art)
		if veggie_art:
			_slice_item()
	elif step in FOODS and step != Step.VEGGIE:
		var food := FOODS.find(step)
		_put_item(FOOD_BOXES[food], FOOD_COLORS[food], pick_art(food_arts, food))
	elif step in FOODS:
		for slice in _slices:
			slice.queue_free()
		_item.scribble = true
		_item.fill_color = FOOD_COLORS[2]
		_item.outline_color = SketchStyle.OUTLINE
		_item.texture = pick_art(food_arts, FOODS.find(step))

func _next() -> void:
	_begin(_step + 1 as Step)

func _put_item(box: Vector2, color: Color, art: Texture2D) -> void:
	var kind := SketchShape.Kind.CIRCLE if box.x == box.y and _step != Step.NOODLE else SketchShape.Kind.RECT
	_item = _add(SketchShape.make(kind, box, color, art), _home)
	_item.scale = Vector2.ZERO
	create_tween().tween_property(_item, "scale", Vector2.ONE, 0.15)

func _process(delta: float) -> void:
	if not _cooking or is_done():
		return
	_heat += delta / cook_time * (foam_heat if _foam.visible else 1.0)
	_marker.position.y = _pot.position.y + 65.0 + GAUGE_BOX.y * (0.5 - _heat)
	if _foam.visible:
		_foam.scale = _foam.scale.move_toward(Vector2.ONE, delta)
	else:
		_foam_wait -= delta
		if _foam_wait <= 0.0:
			_foam.visible = true
			_foam.scale = Vector2.ONE * 0.3
			Sfx.play(self, BUBBLE)
	if _heat >= 1.0:
		_overcook()

func _input(event: InputEvent) -> void:
	if PointerInput.is_press(event):
		_press(PointerInput.position(event))
	elif PointerInput.is_drag(event):
		_drag(event)
	elif PointerInput.is_release(event) and _held:
		_release()

func _press(point: Vector2) -> void:
	if _foam.visible and _pot.contains_global(point):
		_calm_foam()
	elif _step == Step.STOVE_ON or _step == Step.STOVE_OFF:
		if _knob.contains_global(point):
			_turn_knob()
	elif is_instance_valid(_item) and _item.position.distance_to(point) <= grab_radius:
		if _step == Step.CHOP:
			_chop()
		else:
			_held = true
			Sfx.play(self, GRAB)

func _drag(event: InputEvent) -> void:
	if not _held:
		return
	if _step == Step.OPEN:
		_ripped += absf(event.relative.x)
		_item.rotation = sin(_ripped * 0.05) * 0.08
		if _ripped >= rip_length:
			Sfx.play(self, RIP)
			_drop_item()
			_next()
		return
	_item.position = PointerInput.position(event)

func _release() -> void:
	_held = false
	if _step == Step.OPEN:
		return
	if _item.position.distance_to(_pot.position) <= _pot.radius:
		_add_to_pot(FOODS.find(_step))
		_next()
	else:
		create_tween().tween_property(_item, "position", _home, 0.15)

func _chop() -> void:
	Sfx.play(self, CUT, randf_range(1.0, 1.3))
	_cuts += 1
	if _slices:
		for i in _slices.size():
			_slices[i].position.x += CUT_GAP * (0.5 if i >= _cuts else -0.5)
	else:
		_add_cut_line()
	if _cuts == cuts_needed:
		_next()

func _slice_item() -> void:
	var pieces := cuts_needed + 1
	var art_size := veggie_art.get_size()
	var art_scale := minf(FOOD_BOXES[2].x / art_size.x, FOOD_BOXES[2].y / art_size.y)
	var part := Vector2(art_size.x / pieces, art_size.y)
	for i in pieces:
		var slice := Sprite2D.new()
		slice.texture = veggie_art
		slice.region_enabled = true
		slice.region_rect = Rect2(Vector2(part.x * i, 0.0), part)
		slice.scale = Vector2.ONE * art_scale
		slice.position.x = part.x * art_scale * (i - cuts_needed * 0.5)
		_item.add_child(slice)
		_slices.append(slice)
	_item.texture = null
	_item.scribble = false
	_item.fill_color = Color.TRANSPARENT
	_item.outline_color = Color.TRANSPARENT

func _add_cut_line() -> void:
	var cut := SketchStyle.line(SketchStyle.INK, 10.0)
	var box: Vector2 = FOOD_BOXES[2]
	var x := box.x * (float(_cuts) / (cuts_needed + 1) - 0.5)
	cut.points = [Vector2(x, -box.y * 0.6), Vector2(x, box.y * 0.6)]
	_item.add_child(cut)

func _drop_item() -> void:
	var tween := create_tween()
	tween.tween_property(_item, "scale", Vector2.ZERO, 0.12)
	tween.tween_callback(_item.queue_free)

func _add_to_pot(food: int) -> void:
	Sfx.play(self, PLOP)
	_drop_item()
	var piece := SketchShape.make(SketchShape.Kind.CIRCLE, Vector2.ONE * POT_WIDTHS[food], FOOD_COLORS[food], pick_art(pot_food_arts, food))
	piece.position = POT_SPOTS[food]
	_pot.add_child(piece)

func _turn_knob() -> void:
	if _step == Step.STOVE_OFF and _heat < ready_from:
		Sfx.play(self, EARLY)
		var shake := create_tween()
		shake.tween_property(_knob, "rotation", PI * 0.4, 0.06)
		shake.tween_property(_knob, "rotation", PI * 0.5, 0.06)
		return
	Sfx.play(self, KNOB)
	_cooking = _step == Step.STOVE_ON
	_flame.visible = _cooking and flame_art != null
	create_tween().tween_property(_knob, "rotation", PI * 0.5 if _cooking else 0.0, 0.1)
	if _cooking:
		_foam_wait = randf_range(foam_every.x, foam_every.y)
		_next()
		return
	if meal_art:
		_serve()
	else:
		_finish(TEXT_DONE, "eyes_7", "mouth_5")
	win()

func _calm_foam() -> void:
	Sfx.play(self, CALM)
	_foam.visible = false
	_foam_wait = randf_range(foam_every.x, foam_every.y)

func _overcook() -> void:
	_pot.modulate = BURNT
	_finish("OVERCOOKED!", "eyes_8", "mouth_6")
	lose()

func _finish(text: String, eyes: String, mouth: String) -> void:
	_label.text = text
	_foam.visible = false
	if is_instance_valid(_item):
		_item.hide()
	var cat := CatPortrait.new(eyes, mouth)
	cat.position = _home
	cat.scale = Vector2.ONE * 1.4
	add_child(cat)

func _serve() -> void:
	_label.text = TEXT_DONE
	_foam.visible = false
	_add_table()
	var bowl := _add(SketchShape.make(SketchShape.Kind.RECT, Vector2.ONE * 540.0, Color.WHITE, meal_art), Vector2(size.x * 0.5, 395.0))
	bowl.scale = Vector2.ONE * 0.6
	create_tween().tween_property(bowl, "scale", Vector2.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_label.move_to_front()

func _add_table() -> void:
	if table_art:
		var table := TextureRect.new()
		table.texture = table_art
		table.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		table.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		table.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		table.size = size
		add_child(table)
		return
	var height := size.y / PLANKS
	for i in PLANKS:
		var back := ColorRect.new()
		back.color = WOOD[i % WOOD.size()]
		back.size = Vector2(size.x, height + 1.0)
		back.position.y = height * i
		add_child(back)
	for i in PLANKS:
		var plank := SketchShape.make(SketchShape.Kind.RECT, Vector2(size.x + 80.0, height), WOOD[i % WOOD.size()].darkened(0.06))
		plank.outline_color = WOOD_LINE
		plank.outline_width = 8.0
		_add(plank, Vector2(size.x * 0.5, height * (i + 0.5)))
