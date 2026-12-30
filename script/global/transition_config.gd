@tool
class_name TransitionConfig
extends Resource

enum Kind { INSTANT, FADE, SLIDE, CUSTOM, DYNAMIC_FADE, DYNAMIC_SLIDE }

const SHOW_IF := {
	"kind": {
		"color": [Kind.FADE, Kind.SLIDE],
		"duration": [Kind.FADE, Kind.SLIDE, Kind.DYNAMIC_FADE, Kind.DYNAMIC_SLIDE],
		"direction": [Kind.SLIDE, Kind.DYNAMIC_SLIDE],
		"custom_scene": [Kind.CUSTOM],
	},
}

@export var kind := Kind.FADE
@export var color := Color.BLACK
@export var duration := 0.35
@export var direction := Vector2.RIGHT
@export var custom_scene: PackedScene

func _validate_property(property: Dictionary) -> void:
	InspectorFilter.apply(self, property, SHOW_IF)

static func instant() -> TransitionConfig:
	var config := TransitionConfig.new()
	config.kind = Kind.INSTANT
	return config

static func fade(color := Color.BLACK, duration := 0.35) -> TransitionConfig:
	var config := TransitionConfig.new()
	config.kind = Kind.FADE
	config.color = color
	config.duration = duration
	return config

static func slide(direction := Vector2.RIGHT, color := Color.BLACK, duration := 0.35) -> TransitionConfig:
	var config := TransitionConfig.new()
	config.kind = Kind.SLIDE
	config.direction = direction
	config.color = color
	config.duration = duration
	return config

static func custom(scene: PackedScene) -> TransitionConfig:
	var config := TransitionConfig.new()
	config.kind = Kind.CUSTOM
	config.custom_scene = scene
	return config

static func dynamic_fade(duration := 0.35) -> TransitionConfig:
	var config := TransitionConfig.new()
	config.kind = Kind.DYNAMIC_FADE
	config.duration = duration
	return config

static func dynamic_slide(direction := Vector2.LEFT, duration := 0.35) -> TransitionConfig:
	var config := TransitionConfig.new()
	config.kind = Kind.DYNAMIC_SLIDE
	config.direction = direction
	config.duration = duration
	return config
