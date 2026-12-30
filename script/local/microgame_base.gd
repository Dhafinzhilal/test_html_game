class_name MicroGameBase
extends Control

signal decided(won: bool)
signal finished(won: bool)

enum AfterResult { WAIT, SKIP }

@export var instruction := ""
@export var duration := 4.0
@export var win_on_timeout := false

@export_group("After Result")
@export var after_win := AfterResult.WAIT
@export var after_lose := AfterResult.WAIT
@export var skip_time_left := 0.5

var _timer: Timer
var _done := false
var _won := false

func start() -> void:
	_timer = Timer.new()
	_timer.one_shot = true
	add_child(_timer)
	_timer.timeout.connect(_on_timeout)
	_timer.start(duration)
	_on_start()

func win() -> void:
	_decide(true)

func lose() -> void:
	_decide(false)

func get_time_left() -> float:
	return _timer.time_left if _timer else duration

func get_time_ratio() -> float:
	if _timer == null:
		return 1.0
	return clampf(_timer.time_left / duration, 0.0, 1.0)

func is_done() -> bool:
	return _done

func _decide(won: bool) -> void:
	if _done:
		return
	_done = true
	_won = won
	set_process_input(false)
	decided.emit(won)
	var after := after_win if won else after_lose
	if after == AfterResult.SKIP and _timer.time_left > skip_time_left:
		_timer.start(maxf(skip_time_left, 0.01))

func _on_timeout() -> void:
	_decide(win_on_timeout)
	process_mode = Node.PROCESS_MODE_DISABLED
	finished.emit(_won)

func _on_start() -> void:
	pass
