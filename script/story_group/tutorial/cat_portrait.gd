class_name CatPortrait
extends Node2D

const BODY: AtlasPreset = preload("res://source/data/character/body_preset.tres")
const EYES: AtlasPreset = preload("res://source/data/character/eyes_preset.tres")
const MOUTH: AtlasPreset = preload("res://source/data/character/mouth_preset.tres")

var _eyes: PresetSprite
var _mouth: PresetSprite

func _init(eyes := "eyes_1", mouth := "mouth_1") -> void:
	_add_part(BODY, "body")
	_eyes = _add_part(EYES, eyes)
	_mouth = _add_part(MOUTH, mouth)
	_eyes.position.y = -23.0
	_mouth.position.y = -23.0

func set_face(eyes: String, mouth: String) -> void:
	_eyes.part = eyes
	_mouth.part = mouth

func _add_part(preset: AtlasPreset, part: String) -> PresetSprite:
	var sprite := PresetSprite.new()
	sprite.material = SketchStyle.SPRITE_MATERIAL
	sprite.preset = preset
	sprite.part = part
	add_child(sprite)
	return sprite
