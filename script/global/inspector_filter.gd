@tool
class_name InspectorFilter

static func apply(object: Object, property: Dictionary, show_if: Dictionary) -> void:
	if property.name in show_if:
		property.usage |= PROPERTY_USAGE_UPDATE_ALL_IF_MODIFIED
	var listed := false
	for option: String in show_if:
		if property.name in show_if[option]:
			if object.get(option) in show_if[option][property.name]:
				return
			listed = true
	if listed:
		property.usage &= ~PROPERTY_USAGE_EDITOR
