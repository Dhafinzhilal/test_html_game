@tool
class_name PresetSprite
extends Sprite2D

@export var preset: AtlasPreset:
	set(value):
		preset = value
		if preset and part.is_empty() and not preset.parts.is_empty():
			part = preset.parts[0].part_name
		notify_property_list_changed()
		_apply()

@export var part := "":
	set(value):
		part = value
		_apply()

var back_material: Material = SketchStyle.BACK_MATERIAL

var _back: Sprite2D

func _validate_property(property: Dictionary) -> void:
	if property.name == "part" and preset:
		property.hint = PROPERTY_HINT_ENUM
		property.hint_string = ",".join(preset.get_part_names())

func _apply() -> void:
	if preset == null:
		return
	var found := preset.find_part(part)
	if found == null:
		return
	texture = preset.texture
	region_enabled = true
	region_rect = found.region
	offset = -found.pivot
	_apply_back()

func _apply_back() -> void:
	if preset.back == null or Engine.is_editor_hint():
		return
	if _back == null:
		_back = Sprite2D.new()
		_back.material = back_material
		_back.show_behind_parent = true
		add_child(_back, false, INTERNAL_MODE_BACK)
	_back.texture = preset.back
	_back.region_enabled = true
	_back.region_rect = region_rect
	_back.offset = offset
