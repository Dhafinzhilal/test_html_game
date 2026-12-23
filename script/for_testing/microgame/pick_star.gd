extends MicroGameBase

const PICK: AudioStream = preload("res://source/asset/sfx/click/finger_click_01.ogg")
const GOOD: AudioStream = preload("res://source/asset/sfx/coins/coins_01.ogg")
const BAD: AudioStream = preload("res://source/asset/sfx/squeak/squeak_01.ogg")

const KINDS := [SketchShape.Kind.STAR, SketchShape.Kind.CIRCLE, SketchShape.Kind.RECT]
const SPACING := 330.0

var _cards: Array[SketchShape] = []
var _star_index := 0

func _on_start() -> void:
	var order := KINDS.duplicate()
	order.shuffle()
	for i in order.size():
		var card := SketchShape.new()
		card.kind = SketchShape.Kind.RECT
		card.half_size = Vector2(130.0, 160.0)
		card.fill_color = SketchStyle.WHITE
		card.position = Vector2(size.x * 0.5 + (i - 1) * SPACING, size.y * 0.5)
		add_child(card)
		var icon := SketchShape.new()
		icon.kind = order[i]
		icon.radius = 70.0
		icon.half_size = Vector2(60.0, 60.0)
		icon.fill_color = SketchStyle.YELLOW if order[i] == SketchShape.Kind.STAR else Color(0.78, 0.86, 0.95)
		icon.outline_width = 12.0
		card.add_child(icon)
		_cards.append(card)
		if order[i] == SketchShape.Kind.STAR:
			_star_index = i

func _input(event: InputEvent) -> void:
	if not PointerInput.is_press(event):
		return
	for i in _cards.size():
		if _cards[i].contains_global(PointerInput.position(event)):
			_choose(i)
			return

func _choose(index: int) -> void:
	Sfx.play(self, PICK)
	_cards[index].scale = Vector2.ONE * 1.12
	if index == _star_index:
		_cards[index].fill_color = Color(0.8, 0.95, 0.75)
		Sfx.play(self, GOOD)
		win()
	else:
		_cards[index].fill_color = Color(0.98, 0.78, 0.76)
		Sfx.play(self, BAD)
		lose()
