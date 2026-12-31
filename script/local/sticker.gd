class_name Sticker
extends Node2D

const FPS := 8.0
const EDGE_STEPS := 10

@export var art: Texture2D
@export var tint := Color.TRANSPARENT
@export var edge := 7.0
@export var anchor := Vector2(0.5, 0.5)
@export var sway_degrees := 4.0
@export var sway_speed := 2.4

var _home_rotation := 0.0
var _home_scale := Vector2.ONE
var _clock := 0.0

func _ready() -> void:
	_home_rotation = rotation_degrees
	_home_scale = scale
	_clock = position.x * 0.01
	material = SketchStyle.BACK_MATERIAL
	var sprite := Sprite2D.new()
	sprite.texture = art
	sprite.material = _art_material()
	add_child(sprite)
	ScreenFit.pin(self, anchor)

func _process(delta: float) -> void:
	_clock += delta
	var step := floorf(_clock * FPS) / FPS
	rotation_degrees = _home_rotation + sin(step * sway_speed) * sway_degrees
	scale = _home_scale * (1.0 + 0.03 * sin(step * sway_speed * 2.0))

func _art_material() -> Material:
	var masked := art as MaskedArt
	if masked == null:
		return SketchStyle.SPRITE_MATERIAL
	return masked.make_material(tint if tint.a > 0.0 else masked.fill_color)

func _draw() -> void:
	var reach := edge / absf(_home_scale.x)
	for i in EDGE_STEPS:
		draw_texture(art, Vector2.from_angle(TAU * i / EDGE_STEPS) * reach - art.get_size() * 0.5)
