class_name NameEntry
extends Control

signal entered(player: String)

const LETTERS := "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789"
const LENGTH := 3
const ARROW: Texture2D = preload("res://source/asset/ui/icon/arrow_up.tres")
const ENTER: Texture2D = preload("res://source/asset/ui/icon/enter.tres")
const ARROW_SIZE := Vector2(110.0, 78.0)
const LETTER_SIZE := Vector2(110.0, 110.0)
const ENTER_SIZE := Vector2(130.0, 130.0)
const GAP := 18.0
const FONT_SIZE := 100

var _player := "CAT"
var _labels: Array[Label] = []
var _typed := 0

func _ready() -> void:
	_player = Leaderboard.get_last_player()
	var step := ARROW_SIZE.x + GAP
	var left := (size.x - step * LENGTH - ENTER_SIZE.x) * 0.5
	for i in LENGTH:
		var x := left + step * i
		_add_button(ARROW, Vector2(x, 0.0), ARROW_SIZE, _turn.bind(i, 1))
		var label := SketchStyle.label(_player[i], FONT_SIZE, Color.BLACK)
		label.position = Vector2(x, ARROW_SIZE.y)
		label.size = LETTER_SIZE
		add_child(label)
		_labels.append(label)
		var down := _add_button(ARROW, Vector2(x, ARROW_SIZE.y + LETTER_SIZE.y), ARROW_SIZE, _turn.bind(i, -1))
		down.rotation = PI
	var middle := ARROW_SIZE.y + (LETTER_SIZE.y - ENTER_SIZE.y) * 0.5
	var enter := _add_button(ENTER, Vector2(left + step * LENGTH, middle), ENTER_SIZE, _enter)
	enter.fill_color = SketchStyle.YELLOW

func _unhandled_key_input(event: InputEvent) -> void:
	if not is_visible_in_tree() or not event.is_pressed() or event.is_echo():
		return
	var letter := OS.get_keycode_string((event as InputEventKey).keycode)
	if letter.length() == 1 and LETTERS.contains(letter):
		_set_letter(_typed, letter)
		_typed = (_typed + 1) % LENGTH
		get_viewport().set_input_as_handled()

func _add_button(art: Texture2D, at: Vector2, box: Vector2, action: Callable) -> SketchButton:
	var button := SketchButton.new()
	button.art = art
	button.position = at
	button.size = box
	button.pressed.connect(action)
	add_child(button)
	return button

func _turn(index: int, step: int) -> void:
	_set_letter(index, LETTERS[posmod(LETTERS.find(_player[index]) + step, LETTERS.length())])

func _set_letter(index: int, letter: String) -> void:
	_player[index] = letter
	_labels[index].text = letter

func _enter() -> void:
	entered.emit(_player)
