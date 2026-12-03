shader_type spatial;
render_mode diffuse_burley;
#include "res://shaders/common.gdshaderinc"

// Cotswold stone-slate roof. UV.x = metres along the ridge, UV.y = metres down-slope from the ridge.
uniform vec3 col_a : source_color = vec3(0.30, 0.25, 0.21);
uniform vec3 col_b : source_color = vec3(0.45, 0.38, 0.31);
uniform vec3 col_c : source_color = vec3(0.40, 0.37, 0.36);
uniform vec3 moss : source_color = vec3(0.36, 0.38, 0.22);

void fragment() {
	float v = max(UV.y, 0.0);
	float u = UV.x;
	float h0 = 0.10;
	float k = 0.03;
	float N = log((h0 + k * v) / h0) / k;
	float row = floor(N);
	float fy = fract(N);
	float sw = mix(0.20, 0.36, hash11(row * 5.3));
	float x = u / sw + hash11(row * 2.7) * 7.0;
	float cx = floor(x);
	float fx = fract(x);
	float id = hash12(vec2(cx, row));
	vec3 c = mix(col_a, col_b, id);
	if (hash11(id * 37.0) > 0.75) c = mix(c, col_c, 0.6);
	c *= 0.86 + 0.28 * vnoise(vec2(u * 3.0, v * 3.0) + id * 5.0);
	float gap = 1.0 - smoothstep(0.0, 0.05, min(fx, 1.0 - fx) * sw * 6.0);
	float shade = mix(0.5, 1.0, smoothstep(0.0, 0.3, fy));
	float edge = smoothstep(0.88, 1.0, fy);
	c *= shade;
	c *= 1.0 - gap * 0.45;
	c += edge * 0.05;
	// long light / dark streaks down the slope (very characteristic in the anime)
	float streak = fbm(vec2(u * 1.1, v * 0.07));
	c *= 0.72 + 0.56 * streak;
	float mo = smoothstep(0.58, 0.78, fbm(vec2(u, v) * 1.4 + 3.0));
	c = mix(c, moss * (0.8 + 0.4 * vnoise(vec2(u, v) * 20.0)), mo * 0.45);
	ALBEDO = c * COLOR.rgb;
	ROUGHNESS = 0.82;
	float hgt = fy * 0.014 - gap * 0.004;
	NORMAL = perturb_normal(NORMAL, VERTEX, hgt, 1.0);
}
