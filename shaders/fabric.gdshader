shader_type spatial;
render_mode diffuse_burley;
#include "res://shaders/common.gdshaderinc"

// 0 = cloth, 1 = leather, 2 = carpet, 3 = sheer curtain
uniform int mode = 0;

void fragment() {
	vec2 p = UV;
	vec3 c = COLOR.rgb;
	float rough = 1.0;
	float h = 0.0;
	if (mode == 1) {
		float n = fbm(p * 5.0);
		c *= 0.78 + 0.35 * n;
		float crease = smoothstep(0.48, 0.5, abs(fbm(p * 3.0 + 4.0) - 0.5) + 0.48);
		rough = 0.42 + 0.2 * n;
		h = n * 0.002;
		SPECULAR = 0.45;
	} else if (mode == 2) {
		c *= 0.86 + 0.14 * fbm(p * 18.0) + 0.06 * vnoise(p * 90.0);
		h = vnoise(p * 90.0) * 0.001;
	} else {
		c *= 0.9 + 0.12 * fbm(p * 7.0);
		h = vnoise(p * 70.0) * 0.0006;
		if (mode == 3) {
			BACKLIGHT = c * 0.7;
		}
	}
	ALBEDO = c;
	ROUGHNESS = rough;
	NORMAL = perturb_normal(NORMAL, VERTEX, h, 1.0);
}
