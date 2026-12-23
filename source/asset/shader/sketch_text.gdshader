shader_type canvas_item;

#include "res://source/asset/shader/recolor.gdshaderinc"

uniform float amplitude = 2.0;
uniform float frequency = 0.08;
uniform float fps = 8.0;

void vertex() {
	float t = floor(TIME * fps);
	VERTEX += vec2(sin(VERTEX.y * frequency + t * 1.7), cos(VERTEX.x * frequency + t * 2.3)) * amplitude;
}

void fragment() {
	COLOR.rgb = apply_recolor(COLOR.rgb);
}
