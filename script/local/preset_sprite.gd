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
