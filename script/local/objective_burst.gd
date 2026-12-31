class_name ObjectiveBurst
extends Control

const SWAY_FPS := 12.0

@export var font: Font = SketchStyle.FONT
@export var font_size := 88
@export var min_font_size := 36
@export var text_color := SketchStyle.TEXT
@export var outline_color := SketchStyle.INK
@export var outline_size := 16
@export var burst_color := Color(1.0, 0.96, 0.75)
@export var text_area := Vector2(0.62, 0.52)
@export var from_scale := 0.3
@export var pop_duration := 0.32
@export var sway_degrees := 2.0
@export var sway_speed := 5.0

@onready var _burst: TextureRect = $Burst
@onready var _label: Label = $Label

var _tween: Tween
var _clock := 0.0

func _ready() -> void:
	pivot_offset = size * 0.5
	_label.add_theme_font_override("font", font)
	_label.add_theme_color_override("font_color", text_color)
	_label.add_theme_color_override("font_outline_color", outline_color)
	_label.add_theme_constant_override("outline_size", outline_size)
	_burst.self_modulate = burst_color

func _process(delta: float) -> void:
	if not visible:
		return
	_clock += delta
	var step := floorf(_clock * SWAY_FPS) / SWAY_FPS
	rotation_degrees = sin(step * sway_speed) * sway_degrees

func show_text(text: String, tint := Color(0, 0, 0, 0)) -> void:
	_label.text = text
	_fit(text)
	_burst.self_modulate = burst_color if tint.a <= 0.0 else tint
	pivot_offset = size * 0.5
	visible = true
	if _tween:
		_tween.kill()
	scale = Vector2.ONE * from_scale
	modulate.a = 0.0
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(self, "scale", Vector2.ONE, pop_duration).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "modulate:a", 1.0, pop_duration * 0.5)

func hide_burst() -> void:
	if _tween:
		_tween.kill()
	visible = false

func pop_out() -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel(true)
	_tween.tween_property(self, "scale", Vector2.ONE * from_scale, pop_duration)
	_tween.tween_property(self, "modulate:a", 0.0, pop_duration)
	_tween.chain().tween_callback(hide)

func _fit(text: String) -> void:
	var area := size * text_area
	var chosen := font_size
	while chosen > min_font_size:
		var measured := font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, area.x, chosen)
		if measured.y <= area.y and _longest_word(text, chosen) <= area.x:
			break
		chosen -= 4
	_label.add_theme_font_size_override("font_size", chosen)
	_label.size = area
	_label.position = (size - area) * 0.5

func _longest_word(text: String, font_px: int) -> float:
	var longest := 0.0
	for word in text.split(" ", false):
		longest = maxf(longest, font.get_string_size(word, HORIZONTAL_ALIGNMENT_LEFT, -1, font_px).x)
	return longest
