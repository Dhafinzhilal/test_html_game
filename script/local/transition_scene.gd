class_name TransitionScene
extends Control

signal covered
signal revealed

@export var player: AnimationPlayer
@export var cover_animation := &"cover"
@export var reveal_animation := &"reveal"

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if player == null:
		player = get_node_or_null("AnimationPlayer")

func start_cover() -> void:
	_play(cover_animation, covered)

func start_reveal() -> void:
	_play(reveal_animation, revealed)

func _play(animation: StringName, done: Signal) -> void:
	if player == null or not player.has_animation(animation):
		done.emit()
		return
	player.play(animation)
	await player.animation_finished
	done.emit()
