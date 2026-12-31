class_name TitleLettering
extends Control

const FPS := 12.0
const LETTER_DELAY := 0.5
const LOOP_BEATS := 8.0
const CHEER_BEATS: Array[float] = [6.0, 7.0]
const HOP_BEATS := 0.6
const TILTS: Array[float] = [-6.0, 4.0, -3.0, 5.0, -4.0, 6.0, -5.0, 3.0, -4.0, 8.0]
const DROPS: Array[float] = [4.0, -6.0, 6.0, -4.0, 5.0, -5.0, 4.0, -6.0, 3.0, -4.0]

@export var lines: PackedStringArray = ["CUE", "TASTIC!"]
@export var font_size := 174
@export var line_height := 176.0
@export var letter_gap := 12.0
@export var outline_size := 44
@export var fill_color := Color.WHITE
@export var hop_height := 20.0
@export var beat_time := 60.0 / 90.0

var song: SongPlayer

var _letters: Array[Label] = []
var _homes: Array[Vector2] = []

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for row in lines.size():
		_add_line(lines[row], (row + 0.5) * line_height)

func _process(_delta: float) -> void:
	if song == null or not song.playing:
		return
	var beat := floorf(song.get_heard_time() * FPS) / FPS / beat_time
	for i in _letters.size():
		var hop := _hop(beat - i * LETTER_DELAY)
		for cheer in CHEER_BEATS:
			hop = maxf(hop, _hop(beat - cheer))
		_letters[i].position = _homes[i] - Vector2(0.0, hop * hop_height)
		_letters[i].rotation_degrees = TILTS[i % TILTS.size()] * (1.0 - hop * 2.0)

func _hop(beat: float) -> float:
	var phase := fposmod(beat, LOOP_BEATS) / HOP_BEATS
	return sin(phase * PI) if phase < 1.0 else 0.0

func _add_line(text: String, center_y: float) -> void:
	var widths: Array[float] = []
	var total := -letter_gap
	for letter in text:
		var width := SketchStyle.FONT.get_string_size(letter, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		widths.append(width)
		total += width + letter_gap
	var left := (size.x - total) * 0.5
	for i in text.length():
		var label := SketchStyle.label(text[i], font_size, fill_color, outline_size)
		add_child(label)
		move_child(label, 0)
		label.size = Vector2(widths[i], line_height)
		label.size = label.get_combined_minimum_size().max(label.size)
		label.pivot_offset = label.size * 0.5
		var index := _letters.size()
		var home := Vector2(left + widths[i] * 0.5, center_y + DROPS[index % DROPS.size()]) - label.size * 0.5
		label.position = home
		label.rotation_degrees = TILTS[index % TILTS.size()]
		_letters.append(label)
		_homes.append(home)
		left += widths[i] + letter_gap
