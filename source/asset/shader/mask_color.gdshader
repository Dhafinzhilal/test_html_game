shader_type canvas_item;

uniform sampler2D mask : filter_linear, hint_default_black;
uniform sampler2D paper : filter_linear;
uniform vec4 paper_color : source_color = vec4(0.98, 0.96, 0.9, 1.0);
uniform vec4 outline_color : source_color = vec4(0.0);
uniform vec4 fill_color : source_color = vec4(0.0);
uniform vec4 detail_color : source_color = vec4(0.0);
uniform bool colored = false;
uniform float shading : hint_range(0.0, 1.0) = 0.3;
uniform float boost = 1.6;
uniform float colored_boost = 1.35;
uniform float amplitude = 0.002;
uniform float frequency = 24.0;
uniform float fps = 16.0;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

float brightest(vec3 color) {
	return max(color.r, max(color.g, color.b));
}

vec3 crayon(vec3 ink, vec3 color) {
	return color * min(brightest(ink) * colored_boost, 1.0);
}

vec3 paint(vec3 back, vec4 ink, vec3 color) {
	if (colored) {
		return mix(back, crayon(ink.rgb, color), ink.a);
	}
	float light = brightest(mix(vec3(1.0), ink.rgb, ink.a));
	return color * mix(1.0 - shading, 1.0, min(light * boost, 1.0));
}

void fragment() {
	float t = floor(TIME * fps);
	vec2 uv = UV + vec2(sin(UV.y * frequency + t * 1.7), cos(UV.x * frequency + t * 2.3)) * amplitude;
	vec4 ink = texture(TEXTURE, uv);
	vec3 area = texture(mask, uv).rgb;
	float inside = min(area.r + area.g + area.b, 1.0);

	vec2 fit = 1.0 / (SCREEN_PIXEL_SIZE * vec2(textureSize(paper, 0)));
	vec3 back = texture(paper, (SCREEN_UV - 0.5) * fit / max(fit.x, fit.y) + 0.5).rgb * paper_color.rgb;

	vec3 body = mix(back, ink.rgb, ink.a);
	body = mix(body, paint(back, ink, fill_color.rgb), area.g * fill_color.a);
	body = mix(body, paint(back, ink, detail_color.rgb), area.b * detail_color.a);
	body = mix(body, outline_color.rgb, area.r * outline_color.a);

	vec3 edge = colored ? mix(ink.rgb, crayon(ink.rgb, fill_color.rgb), fill_color.a) : mix(ink.rgb, outline_color.rgb, outline_color.a);
	COLOR = vec4(mix(edge, body, inside), max(ink.a, inside)) * tint;
}
