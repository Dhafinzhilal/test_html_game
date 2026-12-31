extends MicroGameBase

const PICK: AudioStream = preload("res://source/asset/sfx/spoon/spoon_on_glass_02.ogg")
const STAR_ART: MaskedArt = preload("res://source/asset/story_group/tutorial/microgame/star.tres")
const SLOT_SIZE := 58.0
const SLOT_GAP := 70.0
const SLOT_Y := 46.0
const FLY_TIME := 0.4
const COLUMNS := 4
const ROWS := 2

@export var first_count := 3
@export var most_count := 7
@export var star_size := 130.0
@export var sky := Rect2(80.0, 90.0, 80.0, 150.0)

@export_group("Art")
@export var star_art: Texture2D
@export var cloud_arts: Array[Texture2D] = []
@export var cloud_count := 3
@export var cloud_width := 300.0
@export var cloud_speed := 26.0

var _stars: Array[SketchShape] = []
var _clouds: Array[SketchShape] = []
var _homes := {}
var _slots: Array[SketchShape] = []
var _caught: Array[SketchShape] = []
var _sky_time := 0.0

func _on_start() -> void:
	_shooting_star()
	_add_clouds()
	var spots := _make_spots()
	var count := grow_count(first_count, most_count)
	_add_slots(count)
	for i in count:
		var star := SketchShape.make(SketchShape.Kind.STAR, Vector2.ONE * star_size, SketchStyle.YELLOW, star_art)
		star.position = spots[i]
		star.rotation = randf_range(-0.3, 0.3)
		add_child(star)
		_stars.append(star)
		_homes[star] = star.position
	decided.connect(_show_result)

func _add_slots(count: int) -> void:
	for i in count:
		var slot := SketchShape.make(SketchShape.Kind.STAR, Vector2.ONE * SLOT_SIZE, SketchStyle.YELLOW, star_art)
		slot.position = Vector2(size.x * 0.5 + (i - (count - 1) * 0.5) * SLOT_GAP, SLOT_Y)
		slot.modulate = Color(0.6, 0.65, 0.9, 0.45)
		add_child(slot)
		_slots.append(slot)

func _shooting_star() -> void:
	var streak := Line2D.new()
	streak.points = PackedVector2Array([Vector2(-190.0, -76.0), Vector2.ZERO])
	streak.width = 9.0
	streak.begin_cap_mode = Line2D.LINE_CAP_ROUND
	streak.end_cap_mode = Line2D.LINE_CAP_ROUND
	streak.gradient = Gradient.new()
	streak.gradient.set_color(0, Color(1.0, 1.0, 1.0, 0.0))
	streak.gradient.set_color(1, Color(1.0, 1.0, 0.85, 0.9))
	streak.position = Vector2(-20.0, -20.0)
	add_child(streak)
	var tween := create_tween().set_loops()
	tween.tween_interval(0.9)
	tween.tween_callback(func() -> void: streak.position = Vector2(randf_range(0.0, 0.5) * size.x, -20.0))
	tween.tween_property(streak, "position", Vector2(1000.0, 400.0), 0.6).as_relative()
	tween.parallel().tween_property(streak, "modulate:a", 0.0, 0.6).from(1.0)
	tween.tween_interval(0.8)

func _add_clouds() -> void:
	var arts := cloud_arts.duplicate()
	arts.shuffle()
	for i in mini(cloud_count, arts.size()):
		var cloud := SketchShape.make(SketchShape.Kind.RECT, Vector2.ONE * cloud_width, Color.WHITE, arts[i])
		cloud.position = Vector2(size.x * (i + 0.5) / cloud_count, randf_range(0.2, 0.8) * size.y)
		add_child(cloud)
		_clouds.append(cloud)

func _process(delta: float) -> void:
	for cloud in _clouds:
		cloud.position.x = wrapf(cloud.position.x + cloud_speed * delta, -cloud_width, size.x + cloud_width)
	_sky_time += delta
	for star in _stars:
		var home: Vector2 = _homes[star]
		var phase := _sky_time * 3.0 + home.x
		star.position = home + Vector2(sin(phase * 0.7), cos(phase)) * 7.0
		star.rotation = 0.18 * sin(phase)
		star.scale = Vector2.ONE * (1.0 + 0.08 * sin(phase * 2.3))

func _make_spots() -> Array[Vector2]:
	var cell := (size - sky.position - sky.size) / Vector2(COLUMNS, ROWS)
	var shift := (cell - Vector2.ONE * star_size) * 0.5
	var spots: Array[Vector2] = []
	for i in COLUMNS * ROWS:
		var center := sky.position + cell * (Vector2(i % COLUMNS, i / COLUMNS) + Vector2.ONE * 0.5)
		spots.append(center + Vector2(randf_range(-shift.x, shift.x), randf_range(-shift.y, shift.y)))
	spots.shuffle()
	return spots

func _input(event: InputEvent) -> void:
	if not PointerInput.is_press(event) and not PointerInput.is_drag(event):
		return
	for star: SketchShape in _stars.duplicate():
		if PointerInput.swiped(event, star.position, star_size * 0.5):
			_collect(star)

func _collect(star: SketchShape) -> void:
	_stars.erase(star)
	Sfx.play(self, PICK, 1.6 - _stars.size() * 0.1)
	_burst(star.position, 6)
	var slot := _slots[_caught.size()]
	_caught.append(star)
	star.move_to_front()
	var tween := create_tween().set_parallel()
	tween.tween_property(star, "position", slot.position, FLY_TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_property(star, "scale", Vector2.ONE * SLOT_SIZE / star_size, FLY_TIME)
	tween.tween_property(star, "rotation", TAU, FLY_TIME)
	if _stars.is_empty():
		win()

func _show_result(won: bool) -> void:
	if not won:
		for star in _stars:
			star.modulate = Color(0.45, 0.5, 0.7, 0.8)
		return
	var tween := create_tween()
	tween.tween_interval(FLY_TIME)
	tween.tween_callback(_burst.bind(Vector2(size.x * 0.5, SLOT_Y + 20.0)))
	for star in _caught:
		tween.parallel().tween_property(star, "scale", Vector2.ONE * SLOT_SIZE / star_size * 1.4, 0.15)

func _burst(point: Vector2, amount := 12) -> void:
	var group := Node2D.new()
	group.position = point
	add_child(group)
	var art_material := STAR_ART.make_material(STAR_ART.fill_color)
	var tween := create_tween().set_parallel()
	for i in amount:
		var spark := Sprite2D.new()
		spark.texture = STAR_ART
		spark.material = art_material
		spark.scale = Vector2.ONE * randf_range(0.3, 0.5)
		group.add_child(spark)
		var target := Vector2.from_angle(TAU * i / amount) * randf_range(170.0, 290.0)
		tween.tween_property(spark, "position", target, 0.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(spark, "rotation", randf_range(-4.0, 4.0), 0.6)
		tween.tween_property(spark, "scale", Vector2.ZERO, 0.25).set_delay(0.35)
	tween.chain().tween_callback(group.queue_free)
