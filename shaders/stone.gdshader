shader_type spatial;
render_mode diffuse_burley;
#include "res://shaders/common.gdshaderinc"

// 0 = Cotswold coursed rubble, 1 = dressed ashlar (quoins, surrounds), 2 = dry stone garden wall,
// 3 = flagstone paving, 4 = interior stone flags (kitchen floor)
uniform int mode = 0;
uniform vec3 col_a : source_color = vec3(0.83, 0.76, 0.61);
uniform vec3 col_b : source_color = vec3(0.67, 0.61, 0.50);
uniform vec3 col_c : source_color = vec3(0.60, 0.60, 0.57);
uniform vec3 mortar : source_color = vec3(0.78, 0.74, 0.66);
uniform float course = 0.2;
uniform float bump = 0.75;
uniform float grime = 1.0;

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = UV;
	vec3 albedo;
	float h = 0.0;
	if (mode == 1) {
		float n = fbm(p * 2.5);
		albedo = mix(col_a, col_b, n * 0.7) * (0.92 + 0.14 * vnoise(p * 22.0));
		albedo *= 1.0 - 0.10 * smoothstep(0.55, 0.9, fbm(vec2(p.x * 6.0, p.y * 0.5)));
		h = fbm3(p * 10.0) * 0.004;
	} else {
		float ch = course;
		float bl_min = 0.28;
		float bl_max = 0.75;
		float mw = 0.018;
		if (mode == 2) { ch = 0.14; bl_min = 0.16; bl_max = 0.45; mw = 0.03; }
		if (mode == 3) { ch = 0.55; bl_min = 0.45; bl_max = 1.1; mw = 0.014; }
		if (mode == 4) { ch = 0.45; bl_min = 0.4; bl_max = 0.8; mw = 0.006; }
		float row = floor(p.y / ch);
		float fy = fract(p.y / ch);
		float rch = ch;
		if ((mode == 0 || mode == 2) && hash11(row * 1.37 + 3.0) < 0.35) {
			float sub = step(0.5, fy);
			row = row * 2.0 + sub + 1000.0;
			fy = fract(fy * 2.0);
			rch = ch * 0.5;
		}
		float bl = mix(bl_min, bl_max, hash11(row * 7.13 + 1.0));
		float x = p.x / bl + hash11(row * 3.71) * 13.0;
		float cx = floor(x);
		float fx = fract(x);
		float id = hash12(vec2(cx, row));
		float jitter = (vnoise(p * 17.0) - 0.5);
		float ex = min(fx, 1.0 - fx) * bl;
		float ey = min(fy, 1.0 - fy) * rch;
		float e = min(ex, ey) + jitter * 0.012;
		float m = 1.0 - smoothstep(mw * 0.45, mw, e);
		vec3 sc = mix(col_a, col_b, smoothstep(0.15, 0.85, id));
		if (hash11(id * 91.7) > 0.84) sc = mix(sc, col_c, 0.75);
		if (hash11(id * 53.1) > 0.92) sc = mix(sc, vec3(0.80, 0.58, 0.40), 0.35);
		sc *= 0.86 + 0.28 * fbm(p * 4.0 + id * 17.0);
		sc *= 0.95 + 0.1 * vnoise(p * 38.0);
		vec3 mc = mortar * (0.85 + 0.2 * vnoise(p * 30.0));
		albedo = mix(sc, mc, m);
		float bulge = smoothstep(0.0, mode == 3 || mode == 4 ? 0.02 : 0.06, e);
		h = bulge * (mode >= 3 ? 0.004 : 0.012) + fbm3(p * 13.0 + id) * 0.004;
		albedo *= mix(0.8, 1.0, smoothstep(0.0, 0.05, e));
		if (mode < 3) {
			albedo *= 1.0 - 0.10 * smoothstep(0.55, 0.85, fbm(vec2(p.x * 5.0, p.y * 0.4)));
		}
	}
	if (mode < 3) {
		float g = 1.0 - smoothstep(0.0, 0.9, wpos.y);
		albedo *= mix(1.0, 0.72, g * 0.6 * grime);
		// patches of green lichen/moss low on walls
		float moss = smoothstep(0.6, 0.8, fbm(p * 1.3 + 7.0)) * (1.0 - smoothstep(0.0, 2.5, wpos.y));
		albedo = mix(albedo, vec3(0.38, 0.45, 0.25) * albedo * 1.6, moss * 0.5 * grime);
	}
	ALBEDO = albedo * COLOR.rgb;
	ROUGHNESS = mode == 4 ? 0.6 : 0.92;
	NORMAL = perturb_normal(NORMAL, VERTEX, h, bump);
}
