shader_type spatial;
render_mode diffuse_burley;
#include "res://shaders/common.gdshaderinc"

uniform vec3 b1 : source_color = vec3(0.56, 0.28, 0.21);
uniform vec3 b2 : source_color = vec3(0.42, 0.20, 0.16);
uniform vec3 mortar : source_color = vec3(0.66, 0.60, 0.54);
uniform float soot = 0.0;

void fragment() {
	vec2 p = UV;
	float bw = 0.22;
	float bh = 0.075;
	float row = floor(p.y / bh);
	float x = p.x / bw + 0.5 * mod(row, 2.0);
	float cx = floor(x);
	float fx = fract(x);
	float fy = fract(p.y / bh);
	float id = hash12(vec2(cx, row));
	float e = min(min(fx, 1.0 - fx) * bw, min(fy, 1.0 - fy) * bh);
	float m = 1.0 - smoothstep(0.003, 0.006, e);
	vec3 c = mix(b1, b2, id) * (0.85 + 0.3 * fbm(p * 8.0 + id * 9.0));
	c = mix(c, mortar * (0.9 + 0.1 * vnoise(p * 40.0)), m);
	c *= mix(1.0, 0.25, soot * smoothstep(0.3, 0.8, fbm(p * 2.0)));
	ALBEDO = c * COLOR.rgb;
	ROUGHNESS = 0.85;
	NORMAL = perturb_normal(NORMAL, VERTEX, (1.0 - m) * 0.004, 1.0);
}
