extends MicroGameBase

const FLIP: AudioStream = preload("res://source/asset/sfx/card/card_swipe_01.ogg")
const SWAP: AudioStream = preload("res://source/asset/sfx/card/card_swipe_02.ogg")
const FLIP_TIME := 0.12
const BACK_COLOR := Color(1.0, 0.85, 0.72)

@export var first_count := 3
@export var most_count := 7
@export var look_time := 1.0
@export var swap_count := 5
@export var swap_time := 0.38
@export var card_size := Vector2(136.0, 196.0)
@export var spacing := 164.0

@export_group("Art")
@export var front_art: Texture2D
@export var back_art: Texture2D
@export var star_art: Texture2D

var _cards: Array[SketchShape] = []
var _star_card: SketchShape
var _star: SketchShape
var _cats := {}
var _can_pick := false

func _on_start() -> void:
	var count := grow_count(first_count, most_count)
	for i in count:
		var card := SketchShape.make(SketchShape.Kind.RECT, card_size, SketchStyle.WHITE, front_art)
		card.outline_color = SketchStyle.INK
		card.position = size * 0.5 + Vector2((i - (count - 1) * 0.5) * spacing, 0.0)
		add_child(card)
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

func _swap(first: SketchShape, second: SketchShape) -> void:
	Sfx.play(self, SWAP, randf_range(0.9, 1.1))
	var tween := create_tween().set_parallel()
	tween.tween_property(first, "position:x", second.position.x, swap_time)
	tween.tween_property(second, "position:x", first.position.x, swap_time)
	for card: SketchShape in [first, second]:
		var lift := -90.0 if card == first else 90.0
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
	_flip(card, true)
	if card == _star_card:
		win()
		return
	_flip(_star_card, true)
	lose()
