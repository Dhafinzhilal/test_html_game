uniform float hue_shift : hint_range(-180.0, 180.0, 1.0) = 0.0;
uniform vec4 recolor : source_color = vec4(1.0, 0.3, 0.3, 1.0);
uniform float recolor_amount : hint_range(0.0, 1.0, 0.01) = 0.0;

const mat3 TO_YIQ = mat3(vec3(0.299, 0.596, 0.211), vec3(0.587, -0.274, -0.523), vec3(0.114, -0.322, 0.312));
const mat3 FROM_YIQ = mat3(vec3(1.0, 1.0, 1.0), vec3(0.956, -0.272, -1.106), vec3(0.621, -0.647, 1.703));

vec3 apply_recolor(vec3 c) {
	if (hue_shift != 0.0) {
		float a = radians(hue_shift);
		float cs = cos(a);
		float sn = sin(a);
		vec3 yiq = TO_YIQ * c;
		yiq.yz = mat2(vec2(cs, sn), vec2(-sn, cs)) * yiq.yz;
		c = clamp(FROM_YIQ * yiq, 0.0, 1.0);
	}
	return mix(c, recolor.rgb, recolor_amount);
}
