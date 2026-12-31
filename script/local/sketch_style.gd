class_name SketchStyle
extends RefCounted

const FONT: Font = preload("res://source/asset/font/Okcok-Fixed.ttf")
const INK_MATERIAL: Material = preload("res://source/asset/shader/dry_ink_material.tres")
const MATERIAL: Material = preload("res://source/asset/shader/sketch_text_material.tres")
const SPRITE_MATERIAL: Material = preload("res://source/asset/shader/sketch_sprite_material.tres")

const BACK_MATERIAL: Material = preload("res://source/asset/shader/paper_back_material.tres")

const PAPER := Color(0.98, 0.96, 0.9)
const OUTLINE := Color(0.443, 0.788, 0.922)
const TEXT := Color(0.349, 0.73, 0.871)
const INK := Color(0.1, 0.18, 0.3)
const GREEN := Color(0.3, 0.75, 0.25)
const RED := Color(0.85, 0.3, 0.3)
const YELLOW := Color(0.99, 0.86, 0.4)
const WHITE := Color(1.0, 1.0, 1.0, 0.8)

static func line(color: Color, width: float) -> Line2D:
	var node := Line2D.new()
	node.material = INK_MATERIAL
	node.texture_mode = Line2D.LINE_TEXTURE_TILE
	node.joint_mode = Line2D.LINE_JOINT_ROUND
	node.begin_cap_mode = Line2D.LINE_CAP_ROUND
	node.end_cap_mode = Line2D.LINE_CAP_ROUND
	node.default_color = color
	node.width = width
	return node

static func label(text: String, size: int, color := TEXT, outline_size := 0, outline_color := INK) -> Label:
	var node := Label.new()
	node.text = text
	node.material = MATERIAL
	node.add_theme_font_override("font", FONT)
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", color)
	node.add_theme_constant_override("outline_size", outline_size)
	node.add_theme_color_override("font_outline_color", outline_color)
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return node
