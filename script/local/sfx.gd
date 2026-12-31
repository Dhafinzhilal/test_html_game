class_name Sfx
extends RefCounted

static func play(from: Node, stream: AudioStream, pitch := 1.0, volume_db := 0.0) -> void:
	if stream == null or not from.is_inside_tree():
		return
	var player := AudioStreamPlayer.new()
	player.stream = stream
	player.pitch_scale = pitch
	player.volume_db = volume_db
	player.bus = GameSettings.SFX
	player.process_mode = Node.PROCESS_MODE_ALWAYS
	player.finished.connect(player.queue_free)
	from.get_tree().root.add_child(player)
	player.play()
