shader_type canvas_item;

#include "res://source/asset/shader/recolor.gdshaderinc"

uniform float amplitude = 0.8;
uniform float frequency = 0.08;
uniform float fps = 8.0;
uniform float dryness : hint_range(0.0, 1.0) = 0.35;
uniform float grain_scale = 0.55;
uniform float edge_roughness = 0.35;
uniform float edge_scale = 0.12;
uniform float softness = 0.12;
uniform float streak_along = 0.45;
uniform float streak_across = 7.0;
uniform float streak_mix : hint_range(0.0, 1.0) = 0.7;

varying vec2 stroke_pos;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float value_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	float t = floor(TIME * fps);
	VERTEX += vec2(sin(VERTEX.y * frequency + t * 1.7), cos(VERTEX.x * frequency + t * 2.3)) * amplitude;
	stroke_pos = VERTEX;
}

void fragment() {
	float t = floor(TIME * fps);
	vec2 shift = vec2(t * 7.13, t * 3.71);
	float across = abs(UV.y * 2.0 - 1.0);
	float edge_noise = value_noise(stroke_pos * edge_scale + shift * 0.1) - 0.5;
	float body = 1.0 - across + edge_noise * edge_roughness;
	float coverage = smoothstep(0.0, softness, body);
	float speck = value_noise(stroke_pos * grain_scale + shift) * 0.6 + value_noise(stroke_pos * grain_scale * 2.3 - shift) * 0.4;
	float streak = value_noise(vec2(UV.x * streak_along, UV.y * streak_across) + shift * 0.05) * 0.7 + value_noise(vec2(UV.x * streak_along * 2.7, UV.y * streak_across * 1.9) - shift * 0.05) * 0.3;
	float grain = mix(speck, streak, streak_mix);
	float dry_limit = dryness * (0.35 + 0.65 * across);
	float ink = smoothstep(dry_limit, dry_limit + 0.12, grain);
	COLOR.rgb = apply_recolor(COLOR.rgb);
	COLOR.a *= coverage * ink;
}
