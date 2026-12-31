extends Control

signal closed

func _ready() -> void:
	$Back.pressed.connect(closed.emit)
	$Story/Board.show_scores(GameManager.Mode.STORY)
	$Endless/Board.show_scores(GameManager.Mode.ENDLESS)
