shader_type canvas_item;

uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform sampler2D paper : filter_linear;
uniform vec4 paper_color : source_color = vec4(0.98, 0.96, 0.9, 1.0);
uniform vec4 shadow_color : source_color = vec4(0.74, 0.69, 0.6, 1.0);
uniform vec4 ink : source_color = vec4(0.1, 0.18, 0.3, 1.0);
uniform vec2 sheet_size = vec2(1280.0, 720.0);
uniform vec4 screen_rect = vec4(0.0, 0.0, 1.0, 1.0);
uniform float ball_size = 330.0;
uniform float outline = 0.0;
uniform float open = 0.0;
uniform float spread = 0.35;
uniform float wiggle = 0.0;
uniform float wiggle_size = 9.0;

varying vec2 place;
varying float flatness;
varying float shade;

void vertex() {
	vec2 sheet = VERTEX;
	flatness = smoothstep(0.0, 1.0, open * (1.0 + spread) - COLOR.b * spread);
	vec2 ball = (COLOR.rg - 0.5) * ball_size;
	vec2 point = mix(ball, sheet * sheet_size, flatness);
	float loose = 1.0 - smoothstep(0.7, 1.0, flatness);
	point += vec2(sin(sheet.x * 37.0 + wiggle), cos(sheet.y * 41.0 + wiggle * 2.0)) * wiggle_size * loose;
	VERTEX = point + normalize(point + vec2(0.001)) * outline;
	place = sheet + 0.5;
	shade = COLOR.a;
}

void fragment() {
	vec3 blank = mix(vec3(1.0), texture(paper, place).rgb, 0.4) * paper_color.rgb;
	vec3 picture = texture(screen, screen_rect.xy + place * screen_rect.zw).rgb;
	float side = dFdx(place.x) * dFdy(place.y) - dFdx(place.y) * dFdy(place.x);
	float printed = side * dFdy(FRAGCOORD.y) > 0.0 ? smoothstep(0.1, 0.55, flatness) : 0.0;
	vec3 color = mix(blank, picture, printed);
	color *= mix(shadow_color.rgb, vec3(1.0), mix(shade, 1.0, smoothstep(0.55, 1.0, flatness)));
	COLOR = vec4(outline > 0.0 ? ink.rgb : color, 1.0);
}
