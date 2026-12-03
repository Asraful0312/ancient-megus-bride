shader_type spatial;
render_mode cull_disabled, diffuse_lambert_wrap, specular_disabled;
#include "res://shaders/common.gdshaderinc"

uniform vec3 root_col : source_color = vec3(0.20, 0.33, 0.10);
uniform vec3 tip_col : source_color = vec3(0.58, 0.74, 0.30);
uniform float wind = 1.0;

varying float h;

void vertex() {
	h = UV.y;
	vec3 wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	float s = sin(TIME * 1.6 + wp.x * 0.5 + wp.z * 0.4) * 0.5 + sin(TIME * 3.3 + wp.x * 1.7 + wp.z) * 0.2;
	vec3 disp = vec3(s, 0.0, s * 0.6) * 0.12 * wind * h * h;
	float sc2 = max(dot(MODEL_MATRIX[0].xyz, MODEL_MATRIX[0].xyz), 1e-4);
	VERTEX += (vec4(disp, 0.0) * MODEL_MATRIX).xyz / sc2;
}

void fragment() {
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	vec3 c = mix(root_col, tip_col, smoothstep(0.0, 1.0, h)) * COLOR.rgb;
	ALBEDO = c;
	BACKLIGHT = c * 0.2;
	ROUGHNESS = 0.9;
}
