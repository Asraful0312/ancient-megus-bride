shader_type spatial;
render_mode diffuse_burley;
#include "res://shaders/common.gdshaderinc"

// 0 = white bathroom wall tiles, 1 = kitchen green decorative band tiles, 2 = black & white checker floor,
// 3 = terracotta floor (conservatory), 4 = red hearth tiles
uniform int mode = 0;

void fragment() {
	vec2 p = UV;
	vec3 c = vec3(1.0);
	float rough = 0.3;
	float size = 0.15;
	if (mode == 2) size = 0.3;
	if (mode == 3) size = 0.3;
	if (mode == 4) size = 0.2;
	vec2 t = p / size;
	vec2 id = floor(t);
	vec2 f = fract(t);
	float e = min(min(f.x, 1.0 - f.x), min(f.y, 1.0 - f.y)) * size;
	float grout = 1.0 - smoothstep(0.0015, 0.004, e);
	float r = hash12(id);
	vec3 grout_col = vec3(0.72, 0.70, 0.66);
	if (mode == 0) {
		c = vec3(0.93, 0.93, 0.90) * (0.96 + 0.05 * r);
	} else if (mode == 1) {
		float band = mod(id.y, 4.0);
		vec3 cream = vec3(0.93, 0.91, 0.82) * (0.96 + 0.05 * r);
		vec3 green = vec3(0.43, 0.56, 0.30);
		if (band >= 1.0 && band <= 2.0) {
			vec2 q = f * 2.0 - 1.0;
			vec2 aq = abs(q);
			float oct = max(max(aq.x, aq.y), (aq.x + aq.y) * 0.72);
			float corner = (2.0 - aq.x - aq.y);
			c = green;
			if (oct < 0.62) c = cream;
			if (oct < 0.40 && oct > 0.30) c = green * 1.1;
			if (corner < 0.42) c = cream;
		} else {
			c = cream;
		}
	} else if (mode == 2) {
		float chk = mod(id.x + id.y, 2.0);
		c = mix(vec3(0.92, 0.91, 0.88), vec3(0.08, 0.08, 0.09), chk) * (0.95 + 0.06 * r);
		grout_col = vec3(0.45);
		rough = 0.25;
	} else if (mode == 3) {
		c = mix(vec3(0.70, 0.36, 0.22), vec3(0.62, 0.30, 0.20), r) * (0.85 + 0.25 * fbm(p * 5.0 + r * 7.0));
		grout_col = vec3(0.62, 0.56, 0.48);
		rough = 0.8;
	} else {
		c = mix(vec3(0.55, 0.24, 0.18), vec3(0.45, 0.20, 0.16), r) * (0.88 + 0.2 * fbm(p * 6.0 + r));
		grout_col = vec3(0.78, 0.74, 0.66);
		rough = 0.6;
	}
	c = mix(c, grout_col, grout);
	ALBEDO = c * COLOR.rgb;
	ROUGHNESS = mix(rough, 0.9, grout);
	NORMAL = perturb_normal(NORMAL, VERTEX, -grout * 0.002, 1.0);
}
