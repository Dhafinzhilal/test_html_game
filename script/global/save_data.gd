class_name SaveData
extends RefCounted

const PATH := "user://save.cfg"

static var _file: ConfigFile

static func get_value(section: String, key: String, default: Variant) -> Variant:
	return _open().get_value(section, key, default)

static func set_value(section: String, key: String, value: Variant) -> void:
	_open().set_value(section, key, value)
	_file.save(PATH)

static func get_flag(key: String, default := false) -> bool:
	return get_value("flags", key, default)

static func set_flag(key: String, value: bool) -> void:
	set_value("flags", key, value)

static func _open() -> ConfigFile:
	if _file == null:
		_file = ConfigFile.new()
		_file.load(PATH)
	return _file
