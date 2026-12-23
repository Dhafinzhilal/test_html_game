class_name SaveData
extends RefCounted

const PATH := "user://save.cfg"

static var _memory := {}

static func get_flag(key: String, default := false) -> bool:
	if _memory.has(key):
		return _memory[key]
	var config := ConfigFile.new()
	if config.load(PATH) == OK:
		return config.get_value("flags", key, default)
	return default

static func set_flag(key: String, value: bool) -> void:
	_memory[key] = value
	var config := ConfigFile.new()
	config.load(PATH)
	config.set_value("flags", key, value)
	config.save(PATH)
