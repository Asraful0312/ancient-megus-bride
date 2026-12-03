shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
#include "res://shaders/common.gdshaderinc"

// Flower card: stem + head. INSTANCE_CUSTOM.w: 0 = daisy, 1 = poppy, 2 = lavender spike, 3 = rose cluster
uniform float aspect = 3.5;

varying float kind;

void vertex() {
	kind = INSTANCE_CUSTOM.w;
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float s = sin(TIME * 1.5 + wp.x * 0.6 + wp.z * 0.5) * 0.5;
	vec3 disp = vec3(s, 0.0, s * 0.6) * 0.06 * UV.y * UV.y;
	float sc2 = max(dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz), 1e-4);
	VERTEX += (vec4(disp, 0.0) * MODEL_MATRIX).xyz / sc2;
}

void fragment() {
	vec2 uv = UV;
	vec3 petal = COLOR.rgb;
	vec3 stem = vec3(0.25, 0.42, 0.14);
	vec3 c = stem;
	float a = 0.0;
	int k = int(kind + 0.5);
	if (k == 2) {
		// lavender spike: dots along upper half
		float st = step(abs(uv.x - 0.5), 0.025) * step(uv.y, 0.95);
		vec2 g = vec2(uv.x * 4.0, uv.y * 4.0 * aspect);
		vec2 cell = floor(g);
		vec2 f = fract(g) - 0.5;
		float dots = step(length(f), 0.42) * step(0.55, uv.y) * step(abs(uv.x - 0.5), 0.22 * (1.1 - (uv.y - 0.55) * 1.5));
		a = max(st, dots);
		c = dots > 0.5 ? petal * (0.85 + 0.3 * hash12(cell)) : stem;
	} else {
		vec2 q = vec2(uv.x - 0.5, (uv.y - 0.84) * aspect);
		float r = length(q);
		float ang = atan(q.y, q.x);
		float shape;
		if (k == 1) {
			shape = 0.36 + 0.08 * abs(cos(ang * 2.0));
		} else if (k == 3) {
			shape = 0.30 + 0.12 * abs(cos(ang * 3.0 + r * 9.0));
		} else {
			shape = 0.24 + 0.22 * pow(abs(cos(ang * 4.0)), 2.0);
		}
		float head = step(r, shape);
		float st = step(abs(uv.x - 0.5), 0.022) * step(uv.y, 0.84);
		a = max(head, st);
		if (head > 0.5) {
			c = petal * (0.8 + 0.3 * r / shape);
			if (k == 0 && r < 0.09) c = vec3(0.95, 0.75, 0.15);
			if (k == 1 && r < 0.08) c = vec3(0.1, 0.08, 0.06);
			if (k == 3) c = petal * (0.7 + 0.4 * fract(r * 8.0));
		}
	}
	if (a < 0.5) {
		discard;
	}
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	ALBEDO = c;
	BACKLIGHT = c * 0.5;
	ROUGHNESS = 0.8;
}
