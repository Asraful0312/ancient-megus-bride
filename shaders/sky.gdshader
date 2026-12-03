shader_type sky;
#include "res://shaders/common.gdshaderinc"

// Painted anime sky: deep blue overhead, pale at the horizon. The cumulus and cirrus are a painted map
// (assets/sky/clouds.png: L = painted tone, A = coverage) that drifts slowly round the sky and is coloured by time of day.
uniform vec3 top_col : source_color = vec3(0.30, 0.54, 0.90);
uniform vec3 horizon_col : source_color = vec3(0.78, 0.86, 0.95);
uniform vec3 ground_col : source_color = vec3(0.32, 0.36, 0.30);
uniform vec3 cloud_col : source_color = vec3(1.0, 1.0, 1.0);
uniform vec3 cloud_shadow : source_color = vec3(0.68, 0.74, 0.86);
uniform float cloud_cover = 0.48;
uniform vec3 cloud_warm : source_color = vec3(1.0, 0.95, 0.84);
uniform sampler2D clouds : hint_default_transparent, filter_linear, repeat_enable;
uniform float cloud_gain = 1.0;
uniform float stars = 0.0;
uniform float sun_glow = 1.0;

// Stars sit at fixed points in a 3D grid of directions. Each one gets its own twinkle rhythm.
vec3 hash33(vec3 p) {
	p = fract(p * vec3(0.1031, 0.1030, 0.0973));
	p += dot(p, p.yxz + 33.33);
	return fract((p.xxy + p.yxx) * p.zyx);
}

vec3 star_layer(vec3 d) {
	vec3 g = d * 95.0;
	vec3 cell = floor(g);
	vec3 h = hash33(cell);
	if (h.x < 0.89) {
		return vec3(0.0);
	}
	vec3 r = hash33(cell + 41.7);
	vec3 pos = cell + 0.3 + 0.4 * r;
	float big = r.z * r.z;
	float dist = length(g - pos);
	float size = mix(0.16, 0.26, big);
	float core = 1.0 - smoothstep(size * 0.25, size, dist);
	float tw = 0.86 + 0.14 * sin(TIME * mix(0.5, 1.6, h.y) + h.z * 6.2831);
	vec3 tint = mix(vec3(0.78, 0.86, 1.0), vec3(1.0, 0.92, 0.78), r.x);
	return tint * core * tw * mix(0.45, 1.5, big);
}

void sky() {
	vec3 d = EYEDIR;
	float y = d.y;
	vec3 c = mix(horizon_col, top_col, smoothstep(0.0, 0.62, pow(clamp(y, 0.0, 1.0), 0.72)));
	if (y < 0.0) {
		c = mix(horizon_col, ground_col, clamp(-y * 5.0, 0.0, 1.0));
	}
	float sd = max(dot(d, LIGHT0_DIRECTION), 0.0);
	vec3 lc = LIGHT0_COLOR * min(LIGHT0_ENERGY, 2.0);
	c += lc * (pow(sd, 600.0) * 3.0 + pow(sd, 40.0) * 0.10 * sun_glow);
	if (AT_CUBEMAP_PASS) {
		// ambient light only needs the average brightness of the clouds
		c = mix(c, cloud_col * cloud_gain * 0.85, cloud_cover * 0.5 * smoothstep(-0.02, 0.2, y));
	} else if (y > 0.0) {
		float u = atan(d.x, -d.z) / 6.2831853 + 0.5 + TIME * 0.00035;
		float v = 1.0 - asin(clamp(y, 0.0, 1.0)) / 1.5707963;
		vec4 painted = textureLod(clouds, vec2(u, v), 0.0);
		float tone = painted.r;
		float cl = painted.a * smoothstep(0.0, 0.012, y);
		// shadows lean towards the sky behind them, so a cloud melts into the blue instead of sitting on it
		vec3 shade = mix(cloud_shadow, c, 0.32);
		vec3 cc = mix(shade, cloud_col, smoothstep(0.3, 0.8, tone));
		cc = mix(cc, cloud_col * cloud_warm, smoothstep(0.86, 1.0, tone) * 0.8);
		cc *= cloud_gain;
		cc += lc * pow(sd, 6.0) * 0.18;
		if (stars > 0.0) {
			c += star_layer(d) * stars * smoothstep(0.02, 0.2, y) * (1.0 - cl);
		}
		c = mix(c, cc, cl);
	}
	COLOR = c;
}
