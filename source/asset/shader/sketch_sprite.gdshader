shader_type canvas_item;

#include "res://source/asset/shader/recolor.gdshaderinc"

uniform float amplitude = 0.006;
uniform float frequency = 28.0;
uniform float fps = 8.0;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	float t = floor(TIME * fps);
	vec2 offset = vec2(sin(UV.y * frequency + t * 1.7), cos(UV.x * frequency + t * 2.3)) * amplitude;
	vec4 tex = texture(TEXTURE, UV + offset);
	COLOR = vec4(apply_recolor(tex.rgb), tex.a) * tint;
}
