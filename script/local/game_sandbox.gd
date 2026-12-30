class_name GameSandbox
extends Node

var speed := 1.0:
	set(value):
		speed = value
		Engine.time_scale = speed
		for child in get_children():
			if child is AudioStreamPlayer:
				child.pitch_scale = speed

func ramp_to(value: float, time: float) -> void:
	create_tween().tween_property(self, "speed", value, time)

func _exit_tree() -> void:
	Engine.time_scale = 1.0
