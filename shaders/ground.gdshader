shader_type spatial;
render_mode diffuse_burley;
#include "res://shaders/common.gdshaderinc"

// 0 = lawn with daisies, 1 = dirt / gravel, 2 = garden soil
uniform int mode = 0;

varying vec3 wpos;
varying float v_broad;     // slow colour drift of the lawn, worked out per vertex (it barely changes across a triangle)

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	v_broad = mode == 3 ? fbm3(wpos.xz * 0.028) : 0.0;
}

void fragment() {
	vec2 p = wpos.xz;
	vec3 c;
	float h = 0.0;
	float rough = 0.95;
	if (mode == 0) {
		vec3 base = vec3(0.2, 0.47, 0.18);
		float n = fbm3(p * 0.028);
		float n3 = vnoise(p * 14.0);
		c = mix(base * 0.92, base * 1.04, smoothstep(0.3, 0.7, n));
		c = mix(c, base * vec3(1.35, 1.28, 0.95) + vec3(0.04, 0.03, 0.0), smoothstep(0.62, 0.85, n) * 0.45);
		c *= 0.68 * (0.94 + 0.08 * n3) * vec3(1.0, 0.98, 0.66);
		// daisies + tiny yellow flowers
		vec2 cell = floor(p * 5.0);
		vec2 f = fract(p * 5.0);
		vec2 o = hash22(cell);
		float r = length(f - (0.2 + 0.6 * o));
		float field = smoothstep(0.35, 0.65, fbm(p * 0.25 + 5.0));
		float daisy = (1.0 - smoothstep(0.05, 0.075, r)) * step(0.80, hash12(cell + 7.0)) * field;
		vec3 dc = hash12(cell + 2.0) > 0.85 ? vec3(0.95, 0.85, 0.3) : vec3(0.97, 0.97, 0.92);
		if (r < 0.022) dc = vec3(0.95, 0.8, 0.2);
		c = mix(c, dc, daisy);
		h = n3 * 0.006;
	} else if (mode == 3) {
		// the whole countryside: garden lawn near the house, painted fields further out
		vec3 base = vec3(0.2, 0.47, 0.18);
		float n = v_broad;
		float n3 = vnoise(p * 14.0);
		vec3 lawn = mix(base * 0.92, base * 1.04, smoothstep(0.3, 0.7, n));
		lawn = mix(lawn, base * vec3(1.35, 1.28, 0.95) + vec3(0.04, 0.03, 0.0), smoothstep(0.62, 0.85, n) * 0.45);
		lawn *= 0.54 * (0.94 + 0.08 * n3) * vec3(1.0, 1.0, 0.52);
		// same warped grid landscape.gd lays its field walls along
		float u = p.x + 14.0 * sin(p.y * 0.017);
		float v = p.y + 11.0 * sin(p.x * 0.013);
		vec2 cell = floor(vec2(u / 120.0, v / 70.0));
		float t = hash12(cell + 11.0);
		vec3 field = t < 0.34 ? vec3(0.085, 0.29, 0.065) : (t < 0.68 ? vec3(0.16, 0.38, 0.065) : vec3(0.31, 0.47, 0.085));
		float stroke = fbm3(vec2(u * 0.02, v * 0.10) + cell * 3.1);
		field *= 0.84 + 0.34 * stroke;
		float out_far = smoothstep(62.0, 118.0, length((p - vec2(20.0, 6.0)) * vec2(1.0, 0.9)));
		float front = smoothstep(46.0, 100.0, p.y);
		c = mix(lawn, field, out_far * mix(0.45, 1.0, front));
		h = n3 * 0.006;
	} else if (mode == 1) {
		float n = fbm(p * 0.8);
		c = mix(vec3(0.62, 0.55, 0.42), vec3(0.50, 0.44, 0.33), n);
		vec2 cell = floor(p * 18.0);
		float peb = hash12(cell);
		c *= 0.94 + 0.12 * peb;
		float grass_m = smoothstep(0.55, 0.75, fbm(p * 0.4 + 2.0));
		c = mix(c, vec3(0.38, 0.5, 0.2), grass_m * 0.6);
		h = peb * 0.004;
	} else {
		float n = fbm(p * 2.0);
		c = mix(vec3(0.30, 0.22, 0.15), vec3(0.22, 0.16, 0.11), n);
		c *= 0.85 + 0.25 * vnoise(p * 40.0);
		h = n * 0.01;
	}
	ALBEDO = mode == 3 ? c : c * COLOR.rgb;
	ROUGHNESS = rough;
	if (mode != 3) {
		NORMAL = perturb_normal(NORMAL, VERTEX, h, 1.0);
	}
}
