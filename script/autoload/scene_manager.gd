extends Node

var _host: Control
var _transition: TransitionLayer
var _screen: Node
var _busy := false

func register(host: Control, transition: TransitionLayer) -> void:
	_host = host
	_transition = transition

func go_to(to: PackedScene, transition: TransitionConfig = null) -> void:
	if transition == null:
		transition = TransitionConfig.fade()
	if _host == null:
		get_tree().change_scene_to_packed(to)
		return
	while _busy:
		await get_tree().process_frame
	_busy = true
	match transition.kind:
		TransitionConfig.Kind.INSTANT:
			_replace(to.instantiate())
		TransitionConfig.Kind.DYNAMIC_FADE, TransitionConfig.Kind.DYNAMIC_SLIDE:
			await _dynamic(to, transition)
		_:
			await _transition.cover(transition)
			_replace(to.instantiate())
			await _transition.reveal()
	_busy = false

func _dynamic(scene: PackedScene, config: TransitionConfig) -> void:
	var incoming: Variant = scene.instantiate()
	var outgoing: Variant = _screen
	if not _can_animate(incoming) or not _can_animate(outgoing):
		_replace(incoming)
		return
	incoming.process_mode = Node.PROCESS_MODE_DISABLED
	_host.add_child(incoming)
	_transition.hold_input()
	var tween := create_tween().set_parallel(true)
	if config.kind == TransitionConfig.Kind.DYNAMIC_FADE:
		incoming.modulate.a = 0.0
		tween.tween_property(incoming, "modulate:a", 1.0, config.duration)
	else:
		var offset := config.direction.sign() * _host.size
		var incoming_rest: Vector2 = incoming.position
		var outgoing_rest: Vector2 = outgoing.position
		incoming.position = incoming_rest - offset
		tween.tween_property(incoming, "position", incoming_rest, config.duration)
		tween.tween_property(outgoing, "position", outgoing_rest + offset, config.duration)
	await tween.finished
	_transition.release_input()
	_host.remove_child(outgoing)
	outgoing.queue_free()
	_screen = incoming
	incoming.process_mode = Node.PROCESS_MODE_INHERIT

func _can_animate(node: Variant) -> bool:
	return node is Control or node is Node2D

func _replace(next: Node) -> void:
	if _screen:
		_host.remove_child(_screen)
		_screen.queue_free()
	_screen = next
	_host.add_child(_screen)
