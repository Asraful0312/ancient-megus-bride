shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
#include "res://shaders/common.gdshaderinc"

// Foliage cards drawn as MultiMesh instances.
// 0 = clustered tree leaves, 1 = ivy leaf, 2 = conifer needles, 3 = long plant leaf / frond, 4 = round shrub leaves
// INSTANCE_CUSTOM.xyz = world space "volume" normal (gives soft anime-style blob shading), .w = shade 0..1
uniform int mode = 0;
uniform float wind_strength = 1.0;
uniform float translucency = 0.55;

varying vec3 vnorm;
varying float vshade;

void vertex() {
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float ph = wp.x * 0.21 + wp.z * 0.17;
	float s = sin(TIME * 1.1 + ph) * 0.6 + sin(TIME * 2.7 + ph * 3.0 + wp.y) * 0.25;
	vec3 disp = vec3(s, s * 0.2, s * 0.7) * 0.035 * wind_strength * (0.4 + UV.y);
	float sc2 = max(dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz), 1e-4);
	VERTEX += (vec4(disp, 0.0) * MODEL_MATRIX).xyz / sc2;
	vec3 n = INSTANCE_CUSTOM.xyz;
	if (dot(n, n) > 0.01) {
		vnorm = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	} else {
		vnorm = normalize((MODELVIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	}
	vshade = INSTANCE_CUSTOM.w;
}

void fragment() {
	vec2 uv = UV;
	float a = 0.0;
	float tone = 1.0;
	if (mode == 1) {
		vec2 q = (uv - vec2(0.5, 0.42)) * 2.0;
		float ang = atan(q.x, q.y);
		float r = length(q);
		float lobe = 0.55 + 0.32 * pow(abs(cos(ang * 2.5)), 1.4);
		a = step(r, lobe);
		float vein = 1.0 - smoothstep(0.0, 0.05, abs(q.x));
		tone = 0.82 + 0.3 * uv.y - vein * 0.12;
	} else if (mode == 3) {
		vec2 q = uv - 0.5;
		float w = 0.46 * pow(sin(uv.y * 3.14159), 0.8);
		a = step(abs(q.x), w);
		float rib = 1.0 - smoothstep(0.0, 0.03, abs(q.x));
		tone = 0.78 + 0.35 * (abs(q.x) / max(w, 0.01)) - rib * 0.15;
	} else {
		float density = 4.5;
		vec2 stretch = vec2(1.0, 1.9);
		if (mode == 2) { density = 7.0; stretch = vec2(3.2, 0.6); }
		if (mode == 4) { density = 6.0; stretch = vec2(1.0, 1.4); }
		vec2 g = uv * density;
		vec2 cell = floor(g);
		float best = 10.0;
		float bid = 0.0;
		for (int j = -1; j <= 1; j++) {
			for (int i = -1; i <= 1; i++) {
				vec2 c = cell + vec2(float(i), float(j));
				vec2 o = hash22(c);
				vec2 d = g - c - o;
				float an = hash12(c + 3.1) * 6.2831;
				float cs = cos(an);
				float sn = sin(an);
				vec2 rd = vec2(cs * d.x - sn * d.y, sn * d.x + cs * d.y);
				float e = length(rd * stretch);
				if (e < best) {
					best = e;
					bid = hash12(c + 9.0);
				}
			}
		}
		float rad = length(uv - 0.5) * 2.0;
		float edge = 0.94 - (bid - 0.5) * 0.25 + (vnoise(uv * 6.0) - 0.5) * 0.35;
		a = step(best, 0.6) * step(rad, edge);
		tone = 0.78 + 0.42 * bid;
	}
	if (a < 0.5) {
		discard;
	}
	NORMAL = normalize(vnorm);
	vec3 c = COLOR.rgb * tone * (0.7 + 0.3 * vshade);
	ALBEDO = c;
	BACKLIGHT = c * translucency;
	ROUGHNESS = 0.85;
}
