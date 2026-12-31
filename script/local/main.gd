extends Node

@export_file("*.tscn") var first_screen_path := ""

func _ready() -> void:
	GameSettings.apply()
	SceneManager.register($ScreenHost, $TransitionLayer)
	if ResourceLoader.exists(first_screen_path):
		SceneManager.go_to(load(first_screen_path), TransitionConfig.instant())
