class_name CatPortrait
extends Node2D

const BODY: AtlasPreset = preload("res://source/data/character/body_preset.tres")
const EYES: AtlasPreset = preload("res://source/data/character/eyes_preset.tres")
const MOUTH: AtlasPreset = preload("res://source/data/character/mouth_preset.tres")
const HANDS: AtlasPreset = preload("res://source/data/character/hands_preset.tres")
const GRAY_BODY: AtlasPreset = preload("res://source/data/character/body_gray_preset.tres")
const GRAY_MATERIAL: Material = preload("res://source/asset/shader/gray_cat_material.tres")
const GRAY_BACK: Material = preload("res://source/asset/shader/gray_back_material.tres")
const GRAY_FACES: Array[Array] = [["eyes_1", "mouth_4"], ["eyes_7", "mouth_1"]]

var _eyes: PresetSprite
var _mouth: PresetSprite

func _init(eyes := "eyes_1", mouth := "mouth_1", gray := false) -> void:
	add_child(make_part(GRAY_BODY if gray else BODY, "body", gray))
	_eyes = make_part(EYES, eyes, gray)
	_mouth = make_part(MOUTH, mouth, gray)
	add_child(_eyes)
	add_child(_mouth)
	_eyes.position.y = -23.0
	_mouth.position.y = -23.0

func set_face(eyes: String, mouth: String) -> void:
	_eyes.part = eyes
	_mouth.part = mouth

static func make_player() -> CatPortrait:
	var face: Array = GRAY_FACES.pick_random()
	return CatPortrait.new(face[0], face[1], true)

static func make_hand(part: String, gray := false) -> PresetSprite:
	return make_part(HANDS, part, gray)

static func raise_paws(parent: Control, reach := 150.0) -> void:
	for side: float in [-1.0, 1.0]:
		var paw := make_hand("hand_right", true)
		paw.scale = Vector2.ONE * 3.4
		paw.rotation = side * 0.2
		paw.position = Vector2(parent.size.x * 0.5 + side * 400.0, parent.size.y + 130.0)
		parent.add_child(paw)
		var tween := paw.create_tween()
		tween.tween_property(paw, "position:y", parent.size.y - reach, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		for i in 3:
			tween.tween_property(paw, "position:y", parent.size.y - reach + 30.0, 0.125)
			tween.tween_property(paw, "position:y", parent.size.y - reach, 0.125)

static func make_part(preset: AtlasPreset, part: String, gray := false) -> PresetSprite:
	var sprite := PresetSprite.new()
	sprite.material = GRAY_MATERIAL if gray else SketchStyle.SPRITE_MATERIAL
	if gray:
		sprite.back_material = GRAY_BACK
	sprite.preset = preset
	sprite.part = part
	return sprite
