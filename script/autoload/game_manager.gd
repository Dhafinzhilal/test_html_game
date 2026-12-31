extends Node

enum Mode { STORY, ENDLESS }
enum Kind { ORDERED, PREGAME, NORMAL, SPECIAL, BOSS, ENDLESS }

signal run_started
signal round_ready(scene: PackedScene, kind: Kind, speed: float)
signal speed_up(speed: float)
signal lives_changed(lives: int)
signal group_started(group: GroupData)
signal group_cleared(group: GroupData)
signal story_ended
signal game_over(mode: Mode, wins: int)

const GROUP_PATHS: Array[String] = []
const MAX_LIVES := 4
const BOSS_PENALTY := 3
const WIN_POINTS := 100
const BOSS_POINTS := 500
const LIFE_POINTS := 100
const ENDLESS_SPEED_RESET := 20
const FIRST_BOSS_FLAG := "first_boss_cleared"

var groups: Array[GroupData] = []
var mode := Mode.STORY
var lives := MAX_LIVES
var wins := 0
var score := 0
var speed := 1.0
var keep_lives_display := false
var keep_score := false
var round_number := 0
var round_total := 0
var current_group: GroupData
var pending_group: GroupData

var _queue: Array[Dictionary] = []
var _current := {}
var _endless_settings := GroupData.new()
var _endless_pool := []
var _endless_bag := []
var _last_scene: PackedScene

func _ready() -> void:
	for path in GROUP_PATHS:
		if ResourceLoader.exists(path):
			groups.append(load(path))

func start_run() -> void:
	run_started.emit()
	if mode == Mode.ENDLESS:
		start_endless()
	else:
		start_story()

func is_first_time() -> bool:
	return not SaveData.get_flag(FIRST_BOSS_FLAG)

func choose_group(group: GroupData) -> void:
	mode = Mode.STORY
	pending_group = group

func start_story() -> void:
	mode = Mode.STORY
	if pending_group:
		var group := pending_group
		pending_group = null
		_begin_group(group)
	else:
		_begin_group(_find_group(GroupData.Kind.INTRO))

func finish_story() -> void:
	story_ended.emit()

func continue_endless() -> void:
	mode = Mode.ENDLESS
	keep_score = true
	if groups.is_empty():
		groups.append(current_group)

func start_endless() -> void:
	mode = Mode.ENDLESS
	wins = 0
	if not keep_score:
		score = 0
	keep_score = false
	speed = 1.0
	_set_lives(MAX_LIVES)
	round_number = 0
	round_total = 0
	_endless_pool = _collect_endless_pool()
	_endless_bag = []
	_last_scene = null
	if _endless_pool.is_empty():
		push_error("GameManager: no microgames available for endless mode")
		return
	_next_round()

func report_result(won: bool, time_ratio := 0.0) -> void:
	if won:
		wins += 1
		score += _points(time_ratio)
	match _current.kind:
		Kind.ORDERED:
			if not won:
				_retry_current()
		Kind.BOSS:
			if won:
				_on_boss_cleared()
			else:
				_lose_lives(BOSS_PENALTY)
				_retry_current()
		_:
			if not won:
				_lose_lives(1)
	if lives <= 0:
		game_over.emit(mode, wins)
		return
	_next_round()

func _begin_group(group: GroupData) -> void:
	if group == null:
		push_error("GameManager: group not found")
		return
	current_group = group
	wins = 0
	score = 0
	speed = 1.0
	_set_lives(MAX_LIVES)
	_queue = _build_queue(group)
	round_number = 0
	round_total = _queue.size()
	group_started.emit(group)
	_next_round()

func _build_queue(group: GroupData) -> Array[Dictionary]:
	var queue: Array[Dictionary] = []
	if group.kind == GroupData.Kind.INTRO:
		for scene in group.ordered_games:
			queue.append(_entry(scene, Kind.ORDERED))
		return queue
	if group.pregame:
		queue.append(_entry(group.pregame, Kind.PREGAME))
	var normals := _draw_from_bag(group.normal_games, group.normal_count)
	var specials := []
	if group.special_every > 0:
		var slots := floori(float(normals.size()) / group.special_every)
		specials = _draw_from_bag(group.special_games, slots)
	for i in normals.size():
		queue.append(_entry(normals[i], Kind.NORMAL))
		if group.special_every > 0 and (i + 1) % group.special_every == 0 and not specials.is_empty():
			queue.append(_entry(specials.pop_back(), Kind.SPECIAL))
	if group.boss:
		queue.append(_entry(group.boss, Kind.BOSS))
	return queue

func _next_round() -> void:
	if mode == Mode.ENDLESS:
		_current = _entry(_next_endless(), Kind.ENDLESS)
	elif _queue.is_empty():
		_clear_group()
		return
	else:
		_current = _queue.pop_front()
	if not _current.get("retry", false):
		round_number += 1
	var next_speed := 1.0 if _current.kind == Kind.ORDERED else _speed()
	if next_speed > speed:
		speed_up.emit(next_speed)
	speed = next_speed
	round_ready.emit(_current.scene, _current.kind, speed)

func _retry_current() -> void:
	_current["retry"] = true
	_queue.push_front(_current)

func _clear_group() -> void:
	if current_group.kind == GroupData.Kind.INTRO:
		_begin_group(_find_group(GroupData.Kind.STARTER))
	else:
		group_cleared.emit(current_group)

func _points(time_ratio: float) -> int:
	var points := BOSS_POINTS if _current.kind == Kind.BOSS else WIN_POINTS
	return roundi(points * (1.0 + time_ratio) * speed)

func _on_boss_cleared() -> void:
	score += lives * LIFE_POINTS
	if current_group.kind == GroupData.Kind.STARTER:
		SaveData.set_flag(FIRST_BOSS_FLAG, true)

func _next_endless() -> PackedScene:
	if _endless_bag.is_empty():
		_endless_bag = _endless_pool.duplicate()
		_endless_bag.shuffle()
		if _endless_bag.size() > 1 and _endless_bag.back() == _last_scene:
			_endless_bag.push_front(_endless_bag.pop_back())
	_last_scene = _endless_bag.pop_back()
	return _last_scene

func _collect_endless_pool() -> Array:
	var pool := []
	for group in groups:
		var lists := [group.ordered_games, [group.pregame], group.normal_games, group.special_games]
		for list in lists:
			for scene in list:
				if scene != null and not pool.has(scene):
					pool.append(scene)
	return pool

func _find_group(kind: GroupData.Kind) -> GroupData:
	for group in groups:
		if group.kind == kind:
			return group
	return null

func _speed() -> float:
	var settings := _endless_settings if mode == Mode.ENDLESS else current_group
	if settings.speed_up_every <= 0:
		return 1.0
	var rounds := round_number - 1
	if mode == Mode.ENDLESS:
		rounds %= ENDLESS_SPEED_RESET
	var steps := floori(float(rounds) / settings.speed_up_every)
	return minf(1.0 + steps * settings.speed_step, settings.speed_max)

func _set_lives(value: int) -> void:
	lives = value
	lives_changed.emit(lives)

func _lose_lives(amount: int) -> void:
	_set_lives(maxi(lives - amount, 0))

static func _entry(scene: PackedScene, kind: Kind) -> Dictionary:
	return {"scene": scene, "kind": kind}

static func _draw_from_bag(pool: Array, count: int) -> Array:
	var result := []
	var bag := []
	while result.size() < count and not pool.is_empty():
		if bag.is_empty():
			bag = pool.duplicate()
			bag.shuffle()
			if bag.size() > 1 and not result.is_empty() and bag.back() == result.back():
				bag.push_front(bag.pop_back())
		result.append(bag.pop_back())
	return result
