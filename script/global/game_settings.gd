class_name GameSettings
extends RefCounted

const SECTION := "settings"
const MUSIC := &"Music"
const SFX := &"Sfx"

static func apply() -> void:
	for bus: StringName in [MUSIC, SFX]:
		set_volume(bus, get_volume(bus))

static func get_volume(bus: StringName) -> float:
	return SaveData.get_value(SECTION, bus, 1.0)

static func set_volume(bus: StringName, volume: float) -> void:
	var index := AudioServer.get_bus_index(bus)
	AudioServer.set_bus_volume_linear(index, volume)
	AudioServer.set_bus_mute(index, volume <= 0.0)

static func save_volume(bus: StringName, volume: float) -> void:
	SaveData.set_value(SECTION, bus, volume)

static func is_fullscreen() -> bool:
	return DisplayServer.window_get_mode() >= DisplayServer.WINDOW_MODE_FULLSCREEN

static func toggle_fullscreen() -> void:
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if is_fullscreen() else DisplayServer.WINDOW_MODE_FULLSCREEN)
