extends Control

const GROUP_PATH := "res://source/data/story_group/tutorial/story_settings.tres"
const GAME_PATH := "res://source/scene/game.tscn"
const MENU_PATH := "res://source/scene/menu/main_menu.tscn"
const MIN_ROUNDS := 1
const MAX_ROUNDS := 20

static var _rounds := 5
static var _endless := false
static var _boss := true

@onready var _rounds_row: Control = $Panel/Rows/RoundsRow
@onready var _rounds_value: Label = $Panel/Rows/RoundsRow/Value
@onready var _boss_row: Control = $Panel/Rows/BossRow
@onready var _boss_button: Button = $Panel/Rows/BossRow/BossButton
@onready var _mode_button: Button = $Panel/Rows/ModeRow/ModeButton
@onready var _info: Label = $Info

var _group: GroupData

func _ready() -> void:
	_group = load(GROUP_PATH)
	$Panel/Rows/RoundsRow/Minus.pressed.connect(_change_rounds.bind(-1))
	$Panel/Rows/RoundsRow/Plus.pressed.connect(_change_rounds.bind(1))
	_mode_button.pressed.connect(_toggle_mode)
	_boss_button.pressed.connect(_toggle_boss)
	$Panel/Rows/StartButton.pressed.connect(_start)
	$Back.pressed.connect(_back)
	_refresh()

func _change_rounds(step: int) -> void:
	_rounds = clampi(_rounds + step, MIN_ROUNDS, MAX_ROUNDS)
	_refresh()

func _toggle_mode() -> void:
	_endless = not _endless
	_refresh()

func _toggle_boss() -> void:
	_boss = not _boss
	_refresh()

func _refresh() -> void:
	_rounds_value.text = "-" if _endless else str(_rounds)
	_mode_button.text = "ENDLESS" if _endless else "STORY"
	_boss_button.text = "ON" if _boss else "OFF"
	_rounds_row.modulate.a = 0.4 if _endless else 1.0
	_boss_row.modulate.a = 0.4 if _endless else 1.0
	var total := _rounds + (1 if _boss else 0) + floori(float(_rounds) / maxi(_group.special_every, 1))
	if _endless:
		_info.text = "Endless: random microgames until all 4 lives are gone."
	else:
		_info.text = "Story: about %d rounds (%d normal, a special every %d, boss %s)." % [total, _rounds, _group.special_every, "on" if _boss else "off"]

func _back() -> void:
	SceneManager.go_to(load(MENU_PATH), TransitionConfig.dynamic_fade())

func _start() -> void:
	var group := _group.duplicate() as GroupData
	group.normal_count = _rounds
	if not _boss:
		group.boss = null
	GameManager.groups.clear()
	GameManager.groups.append(group)
	if _endless:
		GameManager.mode = GameManager.Mode.ENDLESS
	else:
		GameManager.choose_group(group)
	SceneManager.go_to(load(GAME_PATH), TransitionConfig.dynamic_fade(0.5))
