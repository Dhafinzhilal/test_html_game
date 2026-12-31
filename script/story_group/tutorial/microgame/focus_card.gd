extends MicroGameBase

const FLIP: AudioStream = preload("res://source/asset/sfx/card/card_swipe_01.ogg")
const SWAP: AudioStream = preload("res://source/asset/sfx/card/card_swipe_02.ogg")
const STAR_ART: MaskedArt = preload("res://source/asset/story_group/tutorial/microgame/star.tres")
const MARGIN := 50.0
const BOB := 9.0
const FLIP_TIME := 0.12
const BACK_COLOR := Color(1.0, 0.85, 0.72)

@export var first_count := 3
@export var most_count := 7
@export var look_time := 1.0
@export var swap_count := 5
@export var swap_time := 0.38
@export var card_size := Vector2(200.0, 288.0)
@export var spacing := 240.0

@export_group("Art")
@export var front_art: Texture2D
@export var back_art: Texture2D
@export var star_art: Texture2D

var _cards: Array[SketchShape] = []
var _star_card: SketchShape
var _star: SketchShape
var _cats := {}
var _can_pick := false
var _pick_time := 0.0
var _cue: Label

func _on_start() -> void:
	var count := grow_count(first_count, most_count)
	var fit := minf(1.0, (size.x - MARGIN * 2.0) / (count * spacing))
	card_size *= fit
	spacing *= fit
	for i in count:
		var card := SketchShape.make(SketchShape.Kind.RECT, card_size, SketchStyle.WHITE, front_art)
		card.outline_color = SketchStyle.INK
		card.position = size * 0.5 + Vector2((i - (count - 1) * 0.5) * spacing, 0.0)
		add_child(card)
		_add_shadow(card, card_size)
		_cards.append(card)
		if back_art == null:
			_add_cat(card)
	_star_card = _cards.pick_random()
	_star = SketchShape.make(SketchShape.Kind.STAR, Vector2.ONE * card_size.x * 0.7, SketchStyle.YELLOW, star_art)
	_star_card.add_child(_star)
	_shuffle()

func _add_cat(card: SketchShape) -> void:
	var cat := CatPortrait.new()
	cat.scale = Vector2.ONE * card_size.x / 280.0
	cat.position.y = 14.0
	cat.visible = false
	card.add_child(cat)
	_cats[card] = cat

func _shuffle() -> void:
	await _wait(look_time)
	for card in _cards:
		_flip(card, false)
	await _wait(FLIP_TIME * 3.0)
	for i in swap_count:
		var first: SketchShape = _star_card if i % 2 == 0 else _cards.pick_random()
		var others := _cards.duplicate()
		others.erase(first)
		await _swap(first, others.pick_random())
	_can_pick = true
	_show_cue()

func _swap(first: SketchShape, second: SketchShape) -> void:
	Sfx.play(self, SWAP, randf_range(0.9, 1.1))
	var tween := create_tween().set_parallel()
	tween.tween_property(first, "position:x", second.position.x, swap_time)
	tween.tween_property(second, "position:x", first.position.x, swap_time)
	for card: SketchShape in [first, second]:
		var lift := card_size.y * (-0.46 if card == first else 0.46)
		var side := 1.0 if (second.position.x > first.position.x) == (card == first) else -1.0
		tween.tween_property(card, "rotation", side * 0.12, swap_time * 0.5)
		tween.tween_property(card, "rotation", 0.0, swap_time * 0.5).set_delay(swap_time * 0.5)
		tween.tween_property(card, "position:y", size.y * 0.5 + lift, swap_time * 0.5)
		tween.tween_property(card, "position:y", size.y * 0.5, swap_time * 0.5).set_delay(swap_time * 0.5)
	await tween.finished

func _flip(card: SketchShape, front: bool) -> void:
	Sfx.play(self, FLIP)
	var tween := create_tween()
	tween.tween_property(card, "scale:x", 0.0, FLIP_TIME)
	tween.tween_callback(_show_side.bind(card, front))
	tween.tween_property(card, "scale:x", 1.0, FLIP_TIME)

func _show_side(card: SketchShape, front: bool) -> void:
	card.fill_color = SketchStyle.WHITE if front else BACK_COLOR
	card.texture = front_art if front else back_art
	if card in _cats:
		_cats[card].visible = not front
	if card == _star_card:
		_star.visible = front

func _wait(time: float) -> void:
	await create_tween().tween_interval(time).finished

func _input(event: InputEvent) -> void:
	if not _can_pick or not PointerInput.is_press(event):
		return
	for card in _cards:
		if card.contains_global(PointerInput.position(event)):
			_pick(card)
			return

func _pick(card: SketchShape) -> void:
	_cue.hide()
	card.move_to_front()
	_grab(card)
	_flip(card, true)
	if card == _star_card:
		_celebrate(card)
		win()
		return
	_flip(_star_card, true)
	_shake(card)
	lose()

func _grab(card: SketchShape) -> void:
	var paw := CatPortrait.make_hand("hand_right", true)
	paw.scale = Vector2.ONE * 3.2
	paw.position = Vector2(card.position.x, size.y + 120.0)
	add_child(paw)
	create_tween().tween_property(paw, "position:y", card.position.y + card_size.y * 0.55, 0.12)

func _process(delta: float) -> void:
	if not _can_pick or is_done():
		return
	_pick_time += delta
	for i in _cards.size():
		_cards[i].position.y = size.y * 0.5 + BOB * sin(_pick_time * 6.0) * (1.0 if i % 2 == 0 else -1.0)
	_cue.scale = Vector2.ONE * (1.0 + 0.08 * sin(_pick_time * 9.0))

func _show_cue() -> void:
	_cue = SketchStyle.label("PICK!", 92, SketchStyle.YELLOW, 22)
	_cue.size = Vector2(500.0, 120.0)
	_cue.pivot_offset = _cue.size * 0.5
	_cue.position = Vector2(size.x * 0.5 - 250.0, 50.0)
	add_child(_cue)

func _celebrate(card: SketchShape) -> void:
	var tween := create_tween()
	tween.tween_interval(FLIP_TIME * 2.0)
	tween.tween_callback(_burst.bind(card.position))
	tween.tween_property(card, "scale", Vector2.ONE * 1.18, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(_star, "scale", Vector2.ONE * 1.25, 0.15)
	tween.parallel().tween_property(_star, "rotation", TAU / 5.0, 0.4)

func _shake(card: SketchShape) -> void:
	card.modulate = Color(1.0, 0.45, 0.45)
	var tween := create_tween()
	for i in 6:
		tween.tween_property(card, "rotation", 0.1 if i % 2 == 0 else -0.1, 0.06)
	tween.tween_property(card, "rotation", 0.0, 0.06)
	var reveal := create_tween()
	reveal.tween_interval(FLIP_TIME * 2.0)
	reveal.tween_property(_star, "scale", Vector2.ONE * 1.35, 0.12)
	reveal.tween_property(_star, "scale", Vector2.ONE, 0.12)

func _add_shadow(parent: Node2D, box: Vector2) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.0, 0.0, 0.0, 0.22)
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.12)
	style.shadow_size = 10
	style.set_corner_radius_all(20)
	var shadow := Panel.new()
	shadow.add_theme_stylebox_override("panel", style)
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shadow.show_behind_parent = true
	shadow.size = box
	shadow.position = box * -0.5 + Vector2(10.0, 14.0)
	parent.add_child(shadow)

func _burst(point: Vector2, amount := 12) -> void:
	var group := Node2D.new()
	group.position = point
	add_child(group)
	var art_material := STAR_ART.make_material(STAR_ART.fill_color)
	var tween := create_tween().set_parallel()
	for i in amount:
		var spark := Sprite2D.new()
		spark.texture = STAR_ART
		spark.material = art_material
		spark.scale = Vector2.ONE * randf_range(0.3, 0.5)
		group.add_child(spark)
		var target := Vector2.from_angle(TAU * i / amount) * randf_range(170.0, 290.0)
		tween.tween_property(spark, "position", target, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(spark, "rotation", randf_range(-4.0, 4.0), 0.6)
		tween.tween_property(spark, "scale", Vector2.ZERO, 0.25).set_delay(0.35)
	tween.chain().tween_callback(group.queue_free)
