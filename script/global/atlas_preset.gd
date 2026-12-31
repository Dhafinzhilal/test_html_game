@tool
class_name AtlasPreset
extends Resource

@export var texture: Texture2D
@export var back: Texture2D
@export var parts: Array[AtlasPart] = []

func get_part_names() -> PackedStringArray:
	var names := PackedStringArray()
	for item in parts:
		names.append(item.part_name)
	return names

func find_part(name_to_find: String) -> AtlasPart:
	for item in parts:
		if item.part_name == name_to_find:
			return item
	return null
