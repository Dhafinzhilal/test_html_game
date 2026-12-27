class_name ScreenFit
extends RefCounted

const DESIGN_SIZE := Vector2(1280.0, 720.0)
const TOP_CENTER := Vector2(0.5, 0.0)
const CENTER := Vector2(0.5, 0.5)
const BOTTOM_CENTER := Vector2(0.5, 1.0)

static func pin(node: Node2D, anchor: Vector2) -> void:
	var viewport := node.get_viewport()
	var home := node.position
	var place := func() -> void:
		node.position = home + (viewport.get_visible_rect().size - DESIGN_SIZE) * anchor
	viewport.size_changed.connect(place)
	node.tree_exiting.connect(func() -> void: viewport.size_changed.disconnect(place), CONNECT_ONE_SHOT)
	place.call()
