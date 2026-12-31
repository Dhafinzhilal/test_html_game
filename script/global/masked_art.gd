class_name MaskedArt
extends AtlasTexture

const MATERIAL: ShaderMaterial = preload("res://source/asset/shader/mask_color_material.tres")

@export var mask: Texture2D
@export var outline_color := Color.TRANSPARENT
@export var fill_color := Color.TRANSPARENT
@export var detail_color := Color.TRANSPARENT
@export_range(0.0, 1.0, 0.05) var shading := 0.3
@export var colored := false

func make_material(fill := fill_color) -> ShaderMaterial:
	var material: ShaderMaterial = MATERIAL.duplicate()
	material.set_shader_parameter(&"mask", mask)
	material.set_shader_parameter(&"outline_color", outline_color)
	material.set_shader_parameter(&"fill_color", fill)
	material.set_shader_parameter(&"detail_color", detail_color)
	material.set_shader_parameter(&"shading", shading)
	material.set_shader_parameter(&"colored", colored)
	return material
