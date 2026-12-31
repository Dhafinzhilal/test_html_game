extends MicroGameBase

const PICK: AudioStream = preload("res://source/asset/sfx/spoon/spoon_on_glass_02.ogg")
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

func _on_start() -> void:
	_add_clouds()
	var spots := _make_spots()
	for i in grow_count(first_count, most_count):
		var star := SketchShape.make(SketchShape.Kind.STAR, Vector2.ONE * star_size, SketchStyle.YELLOW, star_art)
		star.position = spots[i]
		star.rotation = randf_range(-0.3, 0.3)
		add_child(star)
		_stars.append(star)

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
	var tween := create_tween().set_parallel()
	tween.tween_property(star, "scale", Vector2.ZERO, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tween.tween_property(star, "rotation", TAU, 0.3)
	if _stars.is_empty():
		win()
