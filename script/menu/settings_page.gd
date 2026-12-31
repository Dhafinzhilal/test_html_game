extends Control

signal closed

const TEST_SOUND: AudioStream = preload("res://source/asset/sfx/pop/pop_02.ogg")

@onready var _fullscreen: Button = $Panel/Rows/Fullscreen/Button

func _ready() -> void:
	_link($Panel/Rows/Music, GameSettings.MUSIC)
	_link($Panel/Rows/Sound, GameSettings.SFX)
	$Panel/Rows/Fullscreen.visible = not OS.has_feature("web_ios")
	_fullscreen.pressed.connect(GameSettings.toggle_fullscreen)
	$Back.pressed.connect(closed.emit)
	resized.connect(_refresh)
	_refresh()

func _link(row: Control, bus: StringName) -> void:
	var slider: SketchSlider = row.get_node("Slider")
	var percent: Label = row.get_node("Percent")
	slider.changed.connect(func(value: float) -> void:
		GameSettings.set_volume(bus, value)
		percent.text = _percent(value))
	slider.settled.connect(func(value: float) -> void:
		GameSettings.save_volume(bus, value)
		if bus == GameSettings.SFX:
			Sfx.play(self, TEST_SOUND))
	slider.value = GameSettings.get_volume(bus)
	percent.text = _percent(slider.value)

func _refresh() -> void:
	_fullscreen.text = "ON" if GameSettings.is_fullscreen() else "OFF"

func _percent(value: float) -> String:
	return "%d%%" % roundi(value * 100.0)
