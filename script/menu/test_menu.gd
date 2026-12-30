extends Control

@export_file("*.tscn") var next_screen_path := "res://source/scene/story_group/tutorial/scene_test.tscn"

var _started := false

func _input(event: InputEvent) -> void:
	if _started or not event.is_pressed() or event.is_echo():
		return
	if event is InputEventMouseButton or event is InputEventScreenTouch or event is InputEventKey or event is InputEventJoypadButton:
		_start()

func _ready() -> void:
	var deviceLabel = $DeviceLabel
	var deviceName: String
	if OS.has_feature("web_android") or OS.has_feature("web_ios"):
		deviceName = "Mobile"
	else:
		deviceName = "Desktop"

	deviceLabel.text = "Current Device on " + '"' + deviceName + '"'

func _start() -> void:
	if not ResourceLoader.exists(next_screen_path):
		push_warning("test_menu: next screen not found: %s" % next_screen_path)
		return
	_started = true
	SceneManager.go_to(load(next_screen_path), TransitionConfig.dynamic_fade())
