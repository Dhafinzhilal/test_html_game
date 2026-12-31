class_name PointerInput
extends RefCounted

static func is_press(event: InputEvent) -> bool:
	return event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed

static func is_release(event: InputEvent) -> bool:
	return event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and not event.pressed

static func is_drag(event: InputEvent) -> bool:
	return event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT != 0

static func position(event: InputEvent) -> Vector2:
	return (event as InputEventMouse).position

static func previous(event: InputEvent) -> Vector2:
	return event.position - event.relative if event is InputEventMouseMotion else position(event)

static func swiped(event: InputEvent, point: Vector2, radius: float) -> bool:
	var nearest := Geometry2D.get_closest_point_to_segment(point, previous(event), position(event))
	return nearest.distance_to(point) <= radius
