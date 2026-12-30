shader_type canvas_item;

uniform vec4 ink_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float white_cut : hint_range(0.0, 0.3, 0.01) = 0.04;
uniform float amplitude = 0.002;
uniform float frequency = 24.0;
uniform float fps = 16.0;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	float t = floor(TIME * fps);
	vec2 offset = vec2(sin(UV.y * frequency + t * 1.7), cos(UV.x * frequency + t * 2.3)) * amplitude;
	vec4 tex = texture(TEXTURE, UV + offset);
	float ink = 1.0 - dot(tex.rgb, vec3(0.299, 0.587, 0.114));
	ink = clamp((ink - white_cut) / (1.0 - white_cut), 0.0, 1.0);
	COLOR = vec4(ink_color.rgb, ink * tex.a * ink_color.a) * tint;
}
