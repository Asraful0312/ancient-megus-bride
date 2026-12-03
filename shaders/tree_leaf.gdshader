shader_type spatial;
render_mode cull_disabled, world_vertex_coords, specular_disabled;

// Anime background trees: every card is a painted clump that turns to face the camera. A card takes one flat
// tone from a short palette, so light and shade meet along leaf-shaped edges the way a background painter draws them.
// INSTANCE_CUSTOM.xyz = world volume normal, .w = height in the crown 0..1. COLOR.rgb = per-tree tint.

global uniform vec3 toon_sun_dir;
global uniform float wind_time;

// 0 broadleaf clumps, 2 fir tiers (turn around Y only), 4 shrub clumps, 5 distant painted masses, 6 round blossoms
uniform int mode = 0;
uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform float sway = 1.0;
uniform float gain = 0.62;
uniform vec3 c0 : source_color = vec3(0.075, 0.25, 0.235);
uniform vec3 c1 : source_color = vec3(0.11, 0.40, 0.22);
uniform vec3 c2 : source_color = vec3(0.24, 0.56, 0.17);
uniform vec3 c3 : source_color = vec3(0.42, 0.67, 0.17);
uniform vec3 c4 : source_color = vec3(0.66, 0.82, 0.27);

varying flat float v_tone;
varying flat vec2 v_cell;
varying flat vec3 v_tint;

float rnd(vec3 p) {
	return fract(sin(dot(p, vec3(12.9898, 78.233, 37.719))) * 43758.5453);
}

void vertex() {
	vec3 o = MODEL_MATRIX[3].xyz;
	float sx = length(MODEL_MATRIX[0].xyz);
	float sy = length(MODEL_MATRIX[1].xyz);
	float id = rnd(o);
	vec2 q = (UV - 0.5) * vec2(sx, sy);
	vec3 right;
	vec3 up;
	if (mode == 2) {
		vec3 to_cam = INV_VIEW_MATRIX[3].xyz - o;
		right = normalize(vec3(to_cam.z, 0.0, -to_cam.x) + vec3(1e-4, 0.0, 0.0));
		up = vec3(0.0, 1.0, 0.0);
	} else {
		float a = id * 6.2831;
		float cs = cos(a);
		float sn = sin(a);
		q = vec2(cs * q.x - sn * q.y, sn * q.x + cs * q.y);
		right = INV_VIEW_MATRIX[0].xyz;
		up = INV_VIEW_MATRIX[1].xyz;
	}
	float ph = o.x * 0.21 + o.z * 0.17;
	float s = sin(wind_time * 1.3 + ph) * 0.6 + sin(wind_time * 3.1 + ph * 3.0 + o.y) * 0.25;
	vec3 wiggle = vec3(s, s * 0.25, s * 0.7) * 0.05 * sway * clamp(sy, 0.5, 2.0);
	VERTEX = o + wiggle + right * q.x + up * q.y;

	vec3 n = INSTANCE_CUSTOM.xyz;
	NORMAL = n;
	float lit = dot(n, toon_sun_dir) * 0.5 + 0.5;
	float tone = mix(lit, INSTANCE_CUSTOM.w, 0.42);
	vec3 view = normalize(o - INV_VIEW_MATRIX[3].xyz);
	tone += pow(max(dot(view, toon_sun_dir), 0.0), 3.0) * 0.14;
	v_tone = tone + (id - 0.5) * 0.11;
	v_tint = COLOR.rgb;
	float pick = fract(id * 7.31);
	if (mode == 2) {
		v_cell = vec2(pick < 0.5 ? 0.0 : 1.0, 1.0);
	} else if (mode == 4) {
		v_cell = vec2(3.0, 0.0);
	} else if (mode == 5) {
		v_cell = vec2(pick < 0.5 ? 2.0 : 3.0, 1.0);
	} else {
		v_cell = vec2(floor(pick * 3.0), 0.0);
	}
}

void fragment() {
	vec2 uv = vec2(UV.x, 1.0 - UV.y);
	if (mode == 6) {
		vec2 b = uv - 0.5;
		float br = length(b) * 2.0;
		float ang = atan(b.y, b.x);
		if (br > 0.82 + 0.16 * cos(ang * 5.0 + v_tone * 40.0)) {
			discard;
		}
		float petal = step(0.36, br) * step(0.0, cos(ang * 5.0 + br * 7.0) + 0.6);
		ALBEDO = v_tint * mix(0.72, 1.0, petal) * 0.6;
		ROUGHNESS = 1.0;
		AO = 1.0;
		AO_LIGHT_AFFECT = 0.0;
	} else {
	vec4 t = texture(atlas, (v_cell + uv) / vec2(4.0, 2.0));
	if (t.a < 0.45) {
		discard;
	}
	float x = v_tone + (pow(t.r, 1.0 / 2.2) - 0.5) * 0.46;
	vec3 c = c0;
	if (x > 0.93) {
		c = c4;
	} else if (x > 0.75) {
		c = c3;
	} else if (x > 0.555) {
		c = c2;
	} else if (x > 0.37) {
		c = c1;
	}
	ALBEDO = c * v_tint * gain;
	ROUGHNESS = 1.0;
	AO = 1.0;
	AO_LIGHT_AFFECT = 0.0;
	}
}

void light() {
	if (LIGHT_IS_DIRECTIONAL) {
		DIFFUSE_LIGHT += LIGHT_COLOR / PI * mix(0.68, 1.0, ATTENUATION);
	}
}
