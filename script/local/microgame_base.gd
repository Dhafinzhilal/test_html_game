class_name MicroGameBase
extends Control

signal finished(won: bool)

@export var instruction := ""
@export var duration := 4.0
@export var win_on_timeout := false

var speed_scale := 1.0

var _timer: Timer
var _done := false

func start(speed: float) -> void:
	speed_scale = speed
	_timer = Timer.new()
	_timer.one_shot = true
	add_child(_timer)
	_timer.timeout.connect(_finish.bind(win_on_timeout))
	_timer.start(duration / speed)
	_on_start()

func win() -> void:
	_finish(true)

func lose() -> void:
	_finish(false)

func get_time_left() -> float:
	return _timer.time_left if _timer else duration

func get_time_ratio() -> float:
	if _timer == null or speed_scale <= 0.0:
		return 1.0
	return clampf(_timer.time_left / (duration / speed_scale), 0.0, 1.0)

func is_done() -> bool:
	return _done

func _finish(won: bool) -> void:
	if _done:
		return
	_done = true
	process_mode = Node.PROCESS_MODE_DISABLED
	if _timer:
		_timer.stop()
	finished.emit(won)

func _on_start() -> void:
	pass
