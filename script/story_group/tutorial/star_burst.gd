class_name StarBurst
extends Node2D

const STAR_ART: MaskedArt = preload("res://source/asset/story_group/tutorial/microgame/star.tres")
const TIME := 0.6

static func spawn(parent: Node, point: Vector2, amount := 12) -> void:
	var burst := StarBurst.new()
	burst.position = point
	parent.add_child(burst)
	burst._throw_stars(amount)

func _throw_stars(amount: int) -> void:
	var art_material := STAR_ART.make_material(STAR_ART.fill_color)
	var tween := create_tween().set_parallel()
	for i in amount:
		var star := Sprite2D.new()
		star.texture = STAR_ART
		star.material = art_material
		star.scale = Vector2.ONE * randf_range(0.3, 0.5)
		add_child(star)
		var target := Vector2.from_angle(TAU * i / amount) * randf_range(170.0, 290.0)
		tween.tween_property(star, "position", target, TIME).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tween.tween_property(star, "scale", Vector2.ZERO, TIME * 0.4).set_delay(TIME * 0.6)
	tween.chain().tween_callback(queue_free)
