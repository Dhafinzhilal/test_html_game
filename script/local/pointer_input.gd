class_name PointerInput
extends RefCounted

static func is_press(event: InputEvent) -> bool:
	return event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed

static func is_release(event: InputEvent) -> bool:
	return event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed

static func position(event: InputEvent) -> Vector2:
	return (event as InputEventMouse).position
