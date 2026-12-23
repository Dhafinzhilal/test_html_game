extends Control

const GAME_PATH := "res://source/scene/game.tscn"
const LAUNCHER_PATH := "res://source/scene/for_testing/microgame_launcher.tscn"

@export var title := "CLEARED!"
@export var title_color := SketchStyle.GREEN

@onready var _title: Label = $Title
@onready var _stats: Label = $Stats

func _ready() -> void:
	_title.text = title
	_title.add_theme_color_override("font_color", title_color)
	_stats.text = "Wins: %d\nRounds: %d" % [GameManager.wins, GameManager.round_number]
	$Buttons/Retry.pressed.connect(_retry)
	$Buttons/Menu.pressed.connect(_menu)

func _retry() -> void:
	if GameManager.mode == GameManager.Mode.STORY:
		GameManager.choose_group(GameManager.current_group)
	SceneManager.go_to(load(GAME_PATH), TransitionConfig.dynamic_fade(0.5))

func _menu() -> void:
	SceneManager.go_to(load(LAUNCHER_PATH), TransitionConfig.dynamic_fade(0.5))
