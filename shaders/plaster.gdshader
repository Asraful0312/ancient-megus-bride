shader_type spatial;
render_mode diffuse_burley;
#include "res://shaders/common.gdshaderinc"

// 0 = plain plaster, 1 = plaster over faint stone blocks (as in the drawing / dining rooms)
uniform int mode = 0;

void fragment() {
	vec2 p = UV;
	vec3 c = COLOR.rgb * (0.93 + 0.08 * fbm(p * 1.5)) * (0.985 + 0.03 * vnoise(p * 35.0));
	float h = vnoise(p * 20.0) * 0.0008;
	if (mode == 1) {
		float bh = 0.32;
		float row = floor(p.y / bh);
		float bw = mix(0.5, 0.8, hash11(row * 3.1));
		float x = p.x / bw + hash11(row * 7.3) * 4.0;
		float fx = fract(x);
		float fy = fract(p.y / bh);
		float e = min(min(fx, 1.0 - fx) * bw, min(fy, 1.0 - fy) * bh);
		float line = 1.0 - smoothstep(0.002, 0.007, e);
		float id = hash12(vec2(floor(x), row));
		c *= 1.0 - line * 0.06;
		c *= 0.97 + 0.05 * id;
		h -= line * 0.0015;
	}
	ALBEDO = c;
	ROUGHNESS = 0.94;
	NORMAL = perturb_normal(NORMAL, VERTEX, h, 1.0);
}
