extends MicroGameBase

const CLAP: AudioStream = preload("res://source/asset/sfx/clap/hand_clap_01.ogg")
const MISS: AudioStream = preload("res://source/asset/sfx/whistle/slide_whistle_down.ogg")
const CAT_SCALE := 2.2
const FRIEND_PAW_SCALE := 2.8
const PLAYER_PAW_SCALE := 3.8
const WAIT_DEPTH := 330.0
const RING_SIZE := 210.0

@export var swing := 175.0
@export var swing_speed := 2.7
@export var speed_step := 0.35
@export var reach := 75.0

var _meeting := Vector2.ZERO
var _friend: CatPortrait
var _player_paw: PresetSprite
var _friend_paw: PresetSprite
var _ring: SketchShape
var _clock := 0.0

func _on_start() -> void:
	_meeting = Vector2(size.x * 0.5 + 260.0, 330.0)
	_friend = CatPortrait.new()
	_friend.position = Vector2(size.x * 0.5 - 90.0, 450.0)
	_friend.scale = Vector2.ONE * CAT_SCALE
	add_child(_friend)
	_ring = SketchShape.make(SketchShape.Kind.CIRCLE, Vector2.ONE * RING_SIZE, SketchStyle.WHITE)
	_ring.position = _meeting
	add_child(_ring)
	_friend_paw = _add_paw("hand_right", FRIEND_PAW_SCALE, false)
	_player_paw = _add_paw("hand_right", PLAYER_PAW_SCALE, true)
	_clock = PI * 0.5 / swing_speed
	_move_paws()

func _process(delta: float) -> void:
	if is_done():
		return
	_clock += delta
	_move_paws()

func _move_paws() -> void:
	var speed := swing_speed + speed_step * (appearance - 1)
	_friend_paw.position = _meeting + Vector2(0.0, sin(_clock * speed) * swing)
	_player_paw.position = _meeting + Vector2(20.0, WAIT_DEPTH + sin(_clock * 8.0) * 8.0)
	_friend.rotation = sin(_clock * 4.0) * 0.04
	_ring.fill_color = SketchStyle.GREEN if _is_aligned() else SketchStyle.WHITE

func _is_aligned() -> bool:
	return absf(_friend_paw.position.y - _meeting.y) <= reach

func _input(event: InputEvent) -> void:
	if not PointerInput.is_press(event) or is_done():
		return
	if _is_aligned():
		_clap()
		win()
	else:
		_miss()
		lose()

func _clap() -> void:
	var tween := create_tween().set_parallel()
	tween.tween_property(_player_paw, "position", _meeting + Vector2(0.0, 95.0), 0.08)
	tween.tween_property(_friend_paw, "position", _meeting + Vector2(0.0, -45.0), 0.08)
	tween.chain().tween_callback(StarBurst.spawn.bind(self, _meeting))
	_friend.set_face("eyes_7", "mouth_5")
	_ring.hide()
	Sfx.play(self, CLAP)

func _miss() -> void:
	var tween := create_tween()
	tween.tween_property(_player_paw, "position", _meeting, 0.1)
	tween.tween_property(_player_paw, "position", _meeting + Vector2(30.0, 520.0), 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	_friend.set_face("eyes_4", "mouth_7")
	_ring.fill_color = SketchStyle.RED
	Sfx.play(self, MISS)

func _add_paw(part: String, zoom: float, gray: bool) -> PresetSprite:
	var paw := CatPortrait.make_hand(part, gray)
	paw.scale = Vector2.ONE * zoom
	add_child(paw)
	return paw
