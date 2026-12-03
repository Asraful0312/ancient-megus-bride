shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
#include "res://shaders/common.gdshaderinc"

uniform float intensity = 1.0;

void fragment() {
	vec2 uv = UV;
	float t = TIME * 1.6;
	float n = fbm(vec2(uv.x * 3.0 + COLOR.r * 10.0, uv.y * 2.0 - t));
	float w = (1.0 - uv.y) * 0.5;
	float shape = 1.0 - smoothstep(w * 0.6, w, abs(uv.x - 0.5 + (n - 0.5) * 0.25 * uv.y));
	shape *= smoothstep(1.0, 0.25, uv.y + (n - 0.5) * 0.5);
	shape *= smoothstep(0.0, 0.08, uv.y);
	vec3 c = mix(vec3(1.0, 0.85, 0.4), vec3(1.0, 0.35, 0.05), uv.y + 0.2);
	ALBEDO = c * shape * intensity * 2.0;
	ALPHA = clamp(shape, 0.0, 1.0);
}
