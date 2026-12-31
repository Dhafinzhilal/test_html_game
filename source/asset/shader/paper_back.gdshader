shader_type canvas_item;

uniform sampler2D paper : filter_linear;
uniform vec4 paper_color : source_color = vec4(0.98, 0.96, 0.9, 1.0);
uniform float amplitude = 0.002;
uniform float frequency = 24.0;
uniform float fps = 16.0;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	float t = floor(TIME * fps);
	vec2 uv = UV + vec2(sin(UV.y * frequency + t * 1.7), cos(UV.x * frequency + t * 2.3)) * amplitude;
	float shape = texture(TEXTURE, uv).a * tint.a;
	vec2 fit = 1.0 / (SCREEN_PIXEL_SIZE * vec2(textureSize(paper, 0)));
	vec2 place = (SCREEN_UV - 0.5) * fit / max(fit.x, fit.y) + 0.5;
	COLOR = vec4(texture(paper, place).rgb * paper_color.rgb, shape);
}
