shader_type spatial;
render_mode diffuse_burley;
#include "res://shaders/common.gdshaderinc"

uniform vec3 field : source_color = vec3(0.80, 0.80, 0.78);
uniform vec3 border : source_color = vec3(0.22, 0.26, 0.55);
uniform vec3 stripe : source_color = vec3(0.92, 0.92, 0.9);
uniform vec2 size = vec2(3.0, 2.0);
uniform int pattern = 0;

void fragment() {
	vec2 m = UV * size;
	vec2 d = min(UV, 1.0 - UV) * size;
	float e = min(d.x, d.y);
	vec3 c = field;
	if (pattern == 1) {
		vec2 q = abs(fract(m * 1.5) - 0.5);
		float dm = q.x + q.y;
		c = mix(field, field * 0.75, step(0.32, dm) * step(dm, 0.38));
	}
	if (e < 0.26) c = border;
	if (e > 0.07 && e < 0.12) c = stripe;
	if (e > 0.17 && e < 0.19) c = stripe;
	if (e < 0.03) c = border * 0.8;
	c *= 0.88 + 0.16 * fbm(m * 9.0) + 0.05 * vnoise(m * 80.0);
	ALBEDO = c;
	ROUGHNESS = 1.0;
	NORMAL = perturb_normal(NORMAL, VERTEX, vnoise(m * 90.0) * 0.001, 1.0);
}
