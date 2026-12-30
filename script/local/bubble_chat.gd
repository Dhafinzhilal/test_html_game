@tool
class_name BubbleChat
extends Control

signal line_started(text: String)
signal char_revealed(index: int)
signal line_revealed
signal line_dismissed
signal line_finished

enum Advance { TAP, AUTO, BOTH, MANUAL }
enum Anim { POP, FADE, SLIDE, NONE }
enum Blip { FOLLOW_TEXT, INTERVAL }
enum Place { MANUAL, TAIL_POINT, ABOVE, LEFT, RIGHT }

const ADVANCE_COOLDOWN_MS := 180
const BORDER_HALF := 6.0
const PATH_STEP := 18.0
const ARC_STEPS := 6

const MOVES := [Anim.POP, Anim.FADE, Anim.SLIDE]
const SHOW_IF := {
	"appear_style": {
		"appear_duration": MOVES,
		"appear_trans": MOVES,
		"appear_ease": MOVES,
		"appear_fps": MOVES,
		"appear_from_scale": [Anim.POP],
		"scale_from_tip": [Anim.POP],
		"appear_slide": [Anim.SLIDE],
	},
	"exit_style": {
		"exit_duration": MOVES,
		"appear_trans": MOVES,
		"appear_ease": MOVES,
		"appear_fps": MOVES,
		"appear_from_scale": [Anim.POP],
		"scale_from_tip": [Anim.POP],
		"appear_slide": [Anim.SLIDE],
	},
	"auto_size": {
		"min_box_size": [true],
	},
	"scribble": {
		"scribble_base": [true],
		"scribble_density": [true],
		"scribble_length": [true],
	},
	"typewriter": {
		"chars_per_second": [true],
	},
	"blip_mode": {
		"blip_every_chars": [Blip.FOLLOW_TEXT],
		"blip_interval": [Blip.INTERVAL],
	},
	"advance_mode": {
		"auto_delay": [Advance.AUTO, Advance.BOTH],
	},
	"placement": {
		"min_tail_length": [Place.TAIL_POINT],
		"above_gap": [Place.ABOVE],
		"above_shift": [Place.ABOVE],
		"side_gap": [Place.LEFT, Place.RIGHT],
		"side_shift": [Place.LEFT, Place.RIGHT],
		"side_tip_offset": [Place.LEFT, Place.RIGHT],
		"screen_margin": [Place.TAIL_POINT, Place.ABOVE, Place.LEFT, Place.RIGHT],
	},
}

@export_group("Text")
@export_multiline var text := "Hello!"
@export var font: Font
@export var font_size := 36
@export var text_color := Color.BLACK
@export var max_text_width := 460.0

@export_group("Font Style")
@export_range(-1.0, 2.0, 0.05) var font_weight := 0.0
@export_range(-0.6, 0.6, 0.01) var font_slant := 0.0
@export_range(-10, 30, 1) var letter_spacing := 0
@export_range(-20, 60, 1) var line_spacing := 0
@export_range(0, 30, 1) var text_outline_size := 0
@export var text_outline_color := Color.WHITE
@export var text_shadow_offset := Vector2.ZERO
@export var text_shadow_color := Color(0.0, 0.0, 0.0, 0.35)

@export_group("Box")
@export var auto_size := true
@export var min_box_size := Vector2(140.0, 90.0)
@export var padding := Vector2(46.0, 36.0)
@export var bubble_color := Color.WHITE
@export var outline_color := Color.BLACK

@export_group("Sketch Fill")
@export var scribble := true
@export_range(0.0, 1.0, 0.01) var scribble_base := 0.3
@export_range(0.2, 5.0, 0.05) var scribble_density := 2.5
@export_range(20.0, 220.0, 1.0) var scribble_length := 80.0

@export_group("Tail")
@export var tail_width := 44.0
@export var min_tail_length := 90.0
@export var corner_radius := 22.0

@export_group("Appear")
@export var appear_style := Anim.POP
@export var appear_duration := 0.22
@export var exit_style := Anim.POP
@export var exit_duration := 0.12
@export var appear_trans: Tween.TransitionType = Tween.TRANS_BACK
@export var appear_ease: Tween.EaseType = Tween.EASE_OUT
@export_range(0.1, 1.0, 0.01) var appear_from_scale := 0.6
@export var appear_slide := Vector2(0.0, 30.0)
@export var scale_from_tip := true
@export_range(0, 60, 1) var appear_fps := 0

@export_group("Reveal")
@export var typewriter := true
@export_range(0.0, 120.0, 1.0) var chars_per_second := 40.0

@export_group("Sound")
@export var blip_sounds: Array[AudioStream] = []
@export var blip_mode := Blip.FOLLOW_TEXT
@export_range(1, 8, 1) var blip_every_chars := 2
@export_range(0.02, 0.5, 0.005) var blip_interval := 0.06
@export var blip_skip_spaces := true
@export_range(-40.0, 6.0, 0.5) var blip_volume_db := -10.0
@export_range(0.5, 2.0, 0.01) var blip_pitch_min := 0.95
@export_range(0.5, 2.0, 0.01) var blip_pitch_max := 1.05
@export var blip_bus: StringName = &"Master"

@export_group("Advance")
@export var advance_mode := Advance.TAP
@export var auto_delay := 1.5

@export_group("Target")
@export var target: Node
@export var target_offset := Vector2(0.0, -150.0)
@export var placement := Place.ABOVE
@export var above_gap := 70.0
@export var above_shift := 0.0
@export var side_gap := 80.0
@export var side_shift := 0.0
@export var side_tip_offset := Vector2(130.0, 110.0)
@export var screen_margin := 16.0

@onready var _fill: Polygon2D = $Fill
@onready var _outline: Line2D = $Outline
@onready var _label: Label = $Label
@onready var _point: Marker2D = $TailPoint

var _scribble: ScribbleFill
var _active := false
var _revealing := false
var _line_id := 0
var _shown := 0
var _total := 0
var _progress := 0.0
var _ready_at := 0
var _tween: Tween
var _tip := Vector2.ZERO
var _slide := Vector2.ZERO
var _base_font: Font
var _styled_font: Font
var _style_key := ""
var _blip_player: AudioStreamPlayer
var _blip_clock := 0.0

func _validate_property(property: Dictionary) -> void:
	InspectorFilter.apply(self, property, SHOW_IF)

func _ready() -> void:
	_base_font = _unwrap(font if font else _label.get_theme_font("font"))
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if not Engine.is_editor_hint():
		_blip_player = AudioStreamPlayer.new()
		_blip_player.max_polyphony = 4
		add_child(_blip_player)
	_apply()
	if not Engine.is_editor_hint():
		visible = false

func _process(delta: float) -> void:
	if Engine.is_editor_hint():
		_apply()
		return
	if not _revealing:
		return
	_progress += delta * chars_per_second
	var count := mini(int(_progress), _total)
	_blip_clock += delta
	while _shown < count:
		_shown += 1
		_label.visible_characters = _shown
		char_revealed.emit(_shown - 1)
		if blip_mode == Blip.FOLLOW_TEXT and _shown % blip_every_chars == 1 % blip_every_chars:
			_blip(_shown - 1)
	if blip_mode == Blip.INTERVAL and _blip_clock >= blip_interval and _shown > 0:
		_blip_clock = fmod(_blip_clock, blip_interval)
		_blip(_shown - 1)
	if _shown >= _total:
		_finish_reveal()

func _input(event: InputEvent) -> void:
	if Engine.is_editor_hint() or not _active:
		return
	if advance_mode == Advance.AUTO or advance_mode == Advance.MANUAL:
		return
	if _is_press(event):
		advance()

func say(new_text: String, new_target: Node = null) -> void:
	if new_target:
		target = new_target
	text = new_text
	scale = Vector2.ONE
	_set_slide(Vector2.ZERO)
	_apply()
	_place()
	pivot_offset = _pivot()
	_update_shape()
	_line_id += 1
	_shown = 0
	_progress = 0.0
	_blip_clock = blip_interval
	_total = _label.get_total_character_count()
	_ready_at = Time.get_ticks_msec() + ADVANCE_COOLDOWN_MS
	_active = true
	visible = true
	_pop_in()
	line_started.emit(text)
	if typewriter and chars_per_second > 0.0 and _total > 0:
		_label.visible_characters = 0
		_revealing = true
	else:
		_label.visible_characters = -1
		_finish_reveal()

func advance() -> void:
	if not _active:
		return
	var now := Time.get_ticks_msec()
	if now < _ready_at:
		return
	_ready_at = now + ADVANCE_COOLDOWN_MS
	if _revealing:
		_label.visible_characters = -1
		_shown = _total
		_finish_reveal()
	else:
		_dismiss()

func hide_bubble() -> void:
	if _active:
		_dismiss()

func _finish_reveal() -> void:
	_revealing = false
	line_revealed.emit()
	if advance_mode == Advance.AUTO or advance_mode == Advance.BOTH:
		_auto_dismiss(_line_id)

func _auto_dismiss(id: int) -> void:
	await get_tree().create_timer(auto_delay).timeout
	if _active and id == _line_id and not _revealing:
		_dismiss()

func _dismiss() -> void:
	_active = false
	line_dismissed.emit()
	_pop_out()

func _apply() -> void:
	_label.text = text
	_label.add_theme_font_size_override("font_size", font_size)
	_label.add_theme_color_override("font_color", text_color)
	_label.add_theme_constant_override("line_spacing", line_spacing)
	_label.add_theme_constant_override("outline_size", text_outline_size)
	_label.add_theme_color_override("font_outline_color", text_outline_color)
	_label.add_theme_constant_override("shadow_offset_x", roundi(text_shadow_offset.x))
	_label.add_theme_constant_override("shadow_offset_y", roundi(text_shadow_offset.y))
	_label.add_theme_color_override("font_shadow_color", text_shadow_color)
	var used_font := _current_font()
	_label.add_theme_font_override("font", used_font)
	var measured := used_font.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, _wrap_width(), font_size)
	var line_count := maxi(roundi(measured.y / maxf(used_font.get_height(font_size), 1.0)), 1)
	var content := Vector2(ceilf(measured.x) + 6.0, ceilf(measured.y) + 4.0 + float(line_count - 1) * line_spacing)
	if auto_size:
		size = (content + padding * 2.0).max(min_box_size)
	var label_width := maxf(size.x - padding.x * 2.0, 1.0)
	_label.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_label.position = Vector2(padding.x, maxf((size.y - content.y) * 0.5, 0.0))
	_label.size = Vector2(label_width, content.y)
	_fill.color = bubble_color
	if not _scribble:
		_add_scribble()
	_scribble.visible = scribble
	if scribble:
		_fill.color.a *= scribble_base
		_scribble.tint = bubble_color
		_scribble.opacity = bubble_color.a
		_scribble.density = scribble_density
		_scribble.stroke_length = scribble_length
	_outline.default_color = outline_color
	pivot_offset = _pivot()
	_update_shape()

func _add_scribble() -> void:
	_scribble = ScribbleFill.new()
	_scribble.material = _fill.material
	_fill.add_sibling(_scribble)

func _place() -> void:
	if not _has_target():
		return
	if placement == Place.MANUAL:
		_tip = _target_point() - global_position
		return
	var screen := get_viewport_rect().size
	var tip := _target_point()
	var wanted := Vector2.ZERO
	if placement == Place.ABOVE:
		wanted = Vector2(tip.x - size.x * 0.5 + above_shift, tip.y - size.y - above_gap)
	elif placement == Place.LEFT or placement == Place.RIGHT:
		tip = _side_tip()
		var x := tip.x - size.x - side_gap if placement == Place.LEFT else tip.x + side_gap
		wanted = Vector2(x, tip.y - size.y * 0.5 + side_shift)
	else:
		wanted = tip - _point.position
		var gap := _gap_to_box(Rect2(wanted, size), tip)
		if gap < min_tail_length:
			var away := Rect2(wanted, size).get_center() - tip
			away = away.normalized() if away.length() > 1.0 else Vector2.UP
			wanted += away * (min_tail_length - gap)
	wanted.x = clampf(wanted.x, screen_margin, maxf(screen_margin, screen.x - size.x - screen_margin))
	wanted.y = clampf(wanted.y, screen_margin, maxf(screen_margin, screen.y - size.y - screen_margin))
	global_position = wanted
	_tip = tip - wanted

func _side_tip() -> Vector2:
	var direction := -1.0 if placement == Place.LEFT else 1.0
	return _target_point() + Vector2(side_tip_offset.x * direction, side_tip_offset.y)

func _wrap_width() -> float:
	if placement != Place.LEFT and placement != Place.RIGHT:
		return max_text_width
	if not _has_target():
		return max_text_width
	var tip := _side_tip()
	var room := tip.x - side_gap - screen_margin
	if placement == Place.RIGHT:
		room = get_viewport_rect().size.x - tip.x - side_gap - screen_margin
	return clampf(room - padding.x * 2.0 - 6.0, 160.0, max_text_width)

func _gap_to_box(rect: Rect2, point: Vector2) -> float:
	var dx := maxf(maxf(rect.position.x - point.x, 0.0), point.x - rect.end.x)
	var dy := maxf(maxf(rect.position.y - point.y, 0.0), point.y - rect.end.y)
	return Vector2(dx, dy).length()

func _has_target() -> bool:
	return target is Node2D or target is Control

func _target_point() -> Vector2:
	if target is Node2D:
		return (target as Node2D).global_position + target_offset
	if target is Control:
		var control := target as Control
		return control.global_position + control.size * 0.5 + target_offset
	return Vector2.ZERO

func _tip_local() -> Vector2:
	if _has_target() and not Engine.is_editor_hint():
		return _tip
	return _point.position

func _update_shape() -> void:
	var tip := _tip_local()
	var rect := Rect2(Vector2.ZERO, size).grow(-BORDER_HALF)
	var radius := minf(corner_radius, minf(rect.size.x, rect.size.y) * 0.5)
	var corners := [
		rect.position + Vector2(radius, radius),
		Vector2(rect.end.x - radius, rect.position.y + radius),
		rect.end - Vector2(radius, radius),
		Vector2(rect.position.x + radius, rect.end.y - radius),
	]
	var has_tail := not Rect2(Vector2.ZERO, size).grow(8.0).has_point(tip)
	var tail_side := _tail_side(rect) if has_tail else -1
	var path := PackedVector2Array()
	for side in 4:
		var normal := Vector2.from_angle(-PI * 0.5 + side * PI * 0.5)
		var from: Vector2 = corners[side] + normal * radius
		var to: Vector2 = corners[(side + 1) % 4] + normal * radius
		if side == tail_side:
			_add_edge_with_tail(path, from, to, tip)
		else:
			_add_line(path, from, to)
		var next := (side + 1) % 4
		var arc_start := -PI * 0.5 + side * PI * 0.5
		for step in ARC_STEPS:
			var angle := arc_start + (PI * 0.5) * float(step) / ARC_STEPS
			path.append(corners[next] + Vector2.from_angle(angle) * radius)
	_outline.points = path
	_fill.polygon = path
	_scribble.set_polygon(path)

func _tail_side(rect: Rect2) -> int:
	var delta := _tip_local() - rect.get_center()
	if absf(delta.y) * rect.size.x > absf(delta.x) * rect.size.y:
		return 2 if delta.y > 0.0 else 0
	return 1 if delta.x > 0.0 else 3

func _add_edge_with_tail(path: PackedVector2Array, from: Vector2, to: Vector2, tip: Vector2) -> void:
	var direction := (to - from).normalized()
	var length := from.distance_to(to)
	var half := minf(tail_width * 0.5, length * 0.4)
	var along := clampf((tip - from).dot(direction), half + 4.0, maxf(half + 4.0, length - half - 4.0))
	var start := from + direction * (along - half)
	var finish := from + direction * (along + half)
	_add_line(path, from, start)
	_add_line(path, start, tip)
	_add_line(path, tip, finish)
	_add_line(path, finish, to)

func _add_line(path: PackedVector2Array, from: Vector2, to: Vector2) -> void:
	var steps := maxi(int(from.distance_to(to) / PATH_STEP), 1)
	for step in steps:
		path.append(from.lerp(to, float(step) / steps))

func _unwrap(source: Font) -> Font:
	var current := source
	while current is FontVariation and (current as FontVariation).base_font:
		current = (current as FontVariation).base_font
	return current

func _current_font() -> Font:
	if not _base_font:
		_base_font = _unwrap(font if font else _label.get_theme_font("font"))
	var source := font if font else _base_font
	var key := "%s|%s|%s|%s" % [source.get_instance_id(), font_weight, font_slant, letter_spacing]
	if key == _style_key and _styled_font:
		return _styled_font
	_style_key = key
	if is_zero_approx(font_weight) and is_zero_approx(font_slant) and letter_spacing == 0:
		_styled_font = source
		return _styled_font
	var variation := FontVariation.new()
	variation.base_font = source
	variation.variation_embolden = font_weight
	variation.variation_transform = Transform2D(Vector2(1.0, 0.0), Vector2(font_slant, 1.0), Vector2.ZERO)
	variation.spacing_glyph = letter_spacing
	_styled_font = variation
	return _styled_font

func _blip(index: int) -> void:
	if not _blip_player or blip_sounds.is_empty():
		return
	if blip_skip_spaces and index < text.length() and text[index].strip_edges().is_empty():
		return
	var sound: AudioStream = blip_sounds.pick_random()
	if not sound:
		return
	_blip_player.stream = sound
	_blip_player.volume_db = blip_volume_db
	_blip_player.bus = blip_bus
	_blip_player.pitch_scale = randf_range(minf(blip_pitch_min, blip_pitch_max), maxf(blip_pitch_min, blip_pitch_max))
	_blip_player.play()

func _pivot() -> Vector2:
	return _tip_local() if scale_from_tip else size * 0.5

func _pop_in() -> void:
	_play(true)

func _pop_out() -> void:
	await _play(false)
	visible = false
	line_finished.emit()

func _play(show: bool) -> void:
	if _tween:
		_tween.kill()
	var style := appear_style if show else exit_style
	var duration := appear_duration if show else exit_duration
	var from := 0.0 if show else 1.0
	var to := 1.0 - from
	if style == Anim.NONE or duration <= 0.0:
		_apply_state(to, style)
		return
	_apply_state(from, style)
	_tween = create_tween()
	_tween.tween_method(_step.bind(style, duration), from, to, duration).set_trans(appear_trans).set_ease(appear_ease)
	await _tween.finished
	_apply_state(to, style)

func _step(progress: float, style: Anim, duration: float) -> void:
	var value := progress
	if appear_fps > 0:
		var steps := maxi(roundi(duration * appear_fps), 1)
		value = floorf(progress * steps) / steps
	_apply_state(value, style)

func _apply_state(value: float, style: Anim) -> void:
	var offset := Vector2.ZERO
	scale = Vector2.ONE
	match style:
		Anim.POP:
			scale = Vector2(appear_from_scale, appear_from_scale).lerp(Vector2.ONE, value)
			modulate.a = clampf(value * 2.0, 0.0, 1.0)
		Anim.FADE:
			modulate.a = clampf(value, 0.0, 1.0)
		Anim.SLIDE:
			offset = appear_slide * (1.0 - value)
			modulate.a = clampf(value * 2.0, 0.0, 1.0)
		Anim.NONE:
			modulate.a = clampf(value, 0.0, 1.0)
	_set_slide(offset)

func _set_slide(offset: Vector2) -> void:
	position += offset - _slide
	_slide = offset

func _is_press(event: InputEvent) -> bool:
	if event is InputEventMouseButton:
		return event.pressed and event.button_index == MOUSE_BUTTON_LEFT
	if event is InputEventScreenTouch:
		return event.pressed
	if event is InputEventKey:
		return event.is_action_pressed("ui_accept") and not event.echo
	return false
