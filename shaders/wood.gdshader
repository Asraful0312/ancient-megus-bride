shader_type spatial;
render_mode diffuse_burley;
#include "res://shaders/common.gdshaderinc"

// 0 = furniture grain, 1 = floor planks, 2 = painted wood, 3 = tree bark, 4 = birch bark
uniform int mode = 0;
uniform float plank_w = 0.16;
uniform float gloss = 0.5;

void fragment() {
	vec2 p = UV;
	vec3 base = COLOR.rgb;
	vec3 c = base;
	float h = 0.0;
	float rough = 0.55;
	if (mode == 1) {
		float row = floor(p.x / plank_w);
		float fx = fract(p.x / plank_w);
		float L = mix(1.1, 2.6, hash11(row * 3.3));
		float yy = p.y / L + hash11(row * 7.7) * 5.0;
		float seg = floor(yy);
		float fyy = fract(yy);
		float id = hash12(vec2(row, seg));
		float grain = fbm(vec2(p.x * 45.0, p.y * 2.2) + id * 10.0);
		float rings = sin(p.x * 70.0 + grain * 9.0 + id * 20.0) * 0.5 + 0.5;
		c = base * (0.78 + 0.32 * id) * (0.84 + 0.28 * grain) * (0.94 + 0.08 * rings);
		float dx = min(fx, 1.0 - fx) * plank_w;
		float dy = min(fyy, 1.0 - fyy) * L;
		float gap = 1.0 - smoothstep(0.0008, 0.003, min(dx, dy));
		c *= 1.0 - 0.6 * gap;
		h = -gap * 0.002 + grain * 0.0006;
		rough = mix(0.35, 0.6, grain) + gap * 0.3;
	} else if (mode == 2) {
		c = base * (0.96 + 0.06 * vnoise(p * 6.0));
		rough = 0.45;
		h = vnoise(p * 60.0) * 0.0003;
	} else if (mode == 3) {
		float n = fbm(vec2(p.x * 9.0, p.y * 1.5));
		float cracks = smoothstep(0.45, 0.5, abs(fract(p.x * 6.0 + n * 1.5) - 0.5));
		c = base * (0.7 + 0.45 * n) * (1.0 - cracks * 0.35);
		float moss_m = smoothstep(0.55, 0.75, fbm(p * 2.0 + 9.0));
		c = mix(c, vec3(0.30, 0.38, 0.18), moss_m * 0.45);
		h = n * 0.02 - cracks * 0.01;
		rough = 0.95;
	} else if (mode == 4) {
		float n = fbm(p * vec2(4.0, 1.2));
		float marks = smoothstep(0.62, 0.66, fbm(vec2(p.x * 3.0, p.y * 14.0)));
		c = vec3(0.92, 0.91, 0.87) * (0.85 + 0.2 * n);
		c = mix(c, vec3(0.12, 0.11, 0.1), marks * 0.85);
		rough = 0.8;
		h = n * 0.004 - marks * 0.003;
	} else {
		float grain = fbm(vec2(p.x * 28.0, p.y * 1.6));
		float rings = sin(p.x * 55.0 + grain * 10.0) * 0.5 + 0.5;
		c = base * (0.82 + 0.3 * grain) * (0.95 + 0.07 * rings);
		h = grain * 0.0006;
		rough = mix(0.35, 0.65, grain) * (1.2 - gloss);
	}
	ALBEDO = c;
	ROUGHNESS = clamp(rough, 0.05, 1.0);
	NORMAL = perturb_normal(NORMAL, VERTEX, h, 1.0);
}
