shader_type spatial;
render_mode diffuse_burley;
#include "res://shaders/common.gdshaderinc"

// Still green garden pond: deep painted green with a soft sky sheen.
varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz;
	float n = fbm3(p * 0.45 + vec2(TIME * 0.02, -TIME * 0.015));
	float rip = vnoise(p * 3.2 + vec2(TIME * 0.12, TIME * 0.09));
	vec3 deep = vec3(0.012, 0.085, 0.05);
	vec3 shallow = vec3(0.07, 0.26, 0.10);
	ALBEDO = mix(deep, shallow, smoothstep(0.3, 0.75, n));
	ROUGHNESS = 0.09;
	SPECULAR = 0.7;
	NORMAL = perturb_normal(NORMAL, VERTEX, rip * 0.012, 1.0);
}
