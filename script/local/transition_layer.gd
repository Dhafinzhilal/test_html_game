class_name TransitionLayer
extends CanvasLayer

const SAFETY_TIMEOUT := 5.0

@onready var _cover: ColorRect = $Cover

var _config: TransitionConfig
var _custom: TransitionScene

func cover(config: TransitionConfig) -> void:
	_config = config
	_cover.color = config.color
	_cover.position = Vector2.ZERO
	_cover.modulate.a = 1.0
	_cover.mouse_filter = Control.MOUSE_FILTER_STOP
	_cover.visible = true
	match config.kind:
		TransitionConfig.Kind.FADE:
			_cover.modulate.a = 0.0
			await _animate("modulate:a", 1.0)
		TransitionConfig.Kind.SLIDE:
			_cover.position = -config.direction.sign() * _cover.size
			await _animate("position", Vector2.ZERO)
		TransitionConfig.Kind.CUSTOM:
			await _cover_custom()

func reveal() -> void:
	match _config.kind:
		TransitionConfig.Kind.FADE:
			await _animate("modulate:a", 0.0)
		TransitionConfig.Kind.SLIDE:
			await _animate("position", _config.direction.sign() * _cover.size)
		TransitionConfig.Kind.CUSTOM:
			await _reveal_custom()
	_cover.visible = false
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cover.position = Vector2.ZERO

func hold_input() -> void:
	_cover.color = Color(0, 0, 0, 0)
	_cover.position = Vector2.ZERO
	_cover.modulate.a = 1.0
	_cover.mouse_filter = Control.MOUSE_FILTER_STOP
	_cover.visible = true

func release_input() -> void:
	_cover.visible = false
	_cover.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _animate(property: String, to: Variant) -> void:
	var tween := create_tween()
	tween.tween_property(_cover, property, to, _config.duration)
	await tween.finished

func _cover_custom() -> void:
	_cover.color = Color(0, 0, 0, 0)
	if _config.custom_scene == null:
		push_warning("TransitionLayer: custom transition has no scene")
		return
	_custom = _config.custom_scene.instantiate() as TransitionScene
	if _custom == null:
		push_warning("TransitionLayer: custom scene root must use transition_scene.gd")
		return
	add_child(_custom)
	await _wait_for(_custom.covered, _custom.start_cover)

func _reveal_custom() -> void:
	if _custom == null:
		return
	await _wait_for(_custom.revealed, _custom.start_reveal)
	_custom.queue_free()
	_custom = null

func _wait_for(done: Signal, start: Callable) -> void:
	var finished := [false]
	done.connect(func() -> void: finished[0] = true, CONNECT_ONE_SHOT)
	start.call()
	var elapsed := 0.0
	while not finished[0] and elapsed < SAFETY_TIMEOUT:
		await get_tree().process_frame
		elapsed += get_process_delta_time()
	if not finished[0]:
		push_warning("TransitionLayer: custom transition timed out")
