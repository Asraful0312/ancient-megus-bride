// Shared painterly helpers. See docs/ART_BIBLE.md §5.
global uniform vec2 wind_dir;
global uniform float wind_strength;
global uniform float wind_time;
global uniform vec3 player_pos;
global uniform float occlude_player;
global uniform float rain_wetness;
global uniform float night_amount;
global uniform float overcast;
global uniform float lowpoly;   // 1 = "Low Poly" art style (flat facets, flat colours)
global uniform float anime_style;   // 1 = the anime look (Settings.anime_style): cel shading, outlines
global uniform float pick_borders;  // 0 = hide the pick-up borders (photo mode)
global uniform vec4 sky_horizon;
global uniform vec4 sky_top;
global uniform vec4 sun_tint;
global uniform vec4 grass_light;
global uniform vec4 grass_mid;
global uniform vec4 grass_dark;
global uniform vec4 dirt_color;

// Cheap world->local for direction vectors when the model basis is rotation * uniform-ish scale:
// v_local = transpose(R) * v / s^2  ==  v * mat3(M) / s^2  (row-vector multiply = transpose).
mat3 inverse_scale_rot(mat4 m) {
	float s2 = dot(m[0].xyz, m[0].xyz);
	return mat3(m) / max(s2, 1e-4);
}

float ph_hash12(vec2 p) {
	vec3 p3 = fract(vec3(p.xyx) * 0.1031);
	p3 += dot(p3, p3.yzx + 33.33);
	return fract((p3.x + p3.y) * p3.z);
}

float ph_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(ph_hash12(i), ph_hash12(i + vec2(1.0, 0.0)), u.x),
			mix(ph_hash12(i + vec2(0.0, 1.0)), ph_hash12(i + vec2(1.0, 1.0)), u.x), u.y);
}

float ph_fbm(vec2 p) {
	return ph_noise(p) * 0.6 + ph_noise(p * 2.13 + 7.1) * 0.28 + ph_noise(p * 4.7 + 3.3) * 0.12;
}

// Big soft colour patches for grassy ground. Shared by terrain + grass so they blend.
vec3 ph_grass_color(vec2 xz) {
	float n = ph_fbm(xz * 0.075);
	float n2 = ph_fbm(xz * 0.21 + 11.0);
	vec3 c = mix(grass_dark.rgb, grass_mid.rgb, smoothstep(0.2, 0.55, n));
	c = mix(c, grass_light.rgb, smoothstep(0.5, 0.78, n * 0.7 + n2 * 0.4));
	return c;
}

// Wrapped, softly ramped diffuse with cool shadow fill. Call inside light().
// Returns the value to add to DIFFUSE_LIGHT.
vec3 ph_light(vec3 normal, vec3 light_dir, vec3 light_color, float attenuation,
		vec3 shadow_tint, float wrap, float fill, bool directional) {
	float ndl = dot(normal, light_dir);
	float w = clamp((ndl + wrap) / (1.0 + wrap), 0.0, 1.0);
	float ramp = smoothstep(0.18, 0.72, w);
	float lit = ramp * attenuation;
	vec3 c = light_color / PI;
	// cool shadow fill only from the sun/moon: point lights must fade to zero at their range
	float f = directional ? fill : 0.0;
	return c * lit + c * shadow_tint * (1.0 - lit) * f;
}

// Occlusion window: 1 where a surface sits BETWEEN the camera and the player and covers
// the player's silhouette (dissolve it). Surfaces beside or behind the player stay solid.
float ph_occlusion(vec3 wp, vec3 cam, float radius) {
	vec3 pl = player_pos + vec3(0.0, 0.6, 0.0);   // middle of the character
	vec3 seg = pl - cam;
	float len = length(seg);
	vec3 dir = seg / max(len, 1e-4);
	float along = dot(wp - cam, dir);
	// must be clearly in front of the player (nearer the camera), not just near it
	if (along <= 0.0 || along > len - 0.9) {
		return 0.0;
	}
	float d = length(wp - (cam + dir * along));
	// fade in over the last metre so there is no hard pop as you step behind something
	float front = smoothstep(len - 0.9, len - 1.9, along);
	return (1.0 - smoothstep(radius * 0.5, radius, d)) * front * occlude_player;
}

// Faceted (per-triangle) view-space normal from screen derivatives. Use in fragment().
vec3 ph_facet_normal(vec3 view_vertex, vec3 smooth_n) {
	vec3 c = cross(dFdx(view_vertex), dFdy(view_vertex));
	float len = length(c);
	if (len < 1e-10) {
		return smooth_n;               // degenerate pixel quad (silhouette / tiny triangle)
	}
	vec3 fn = c / len;
	fn = dot(fn, smooth_n) < 0.0 ? -fn : fn;
	// on a triangle edge the screen derivatives mix two faces and the result can point
	// sideways, which lit up as bright specks / white lines on dense meshes (hair):
	// trust the facet normal only where it roughly agrees with the surface normal
	return mix(smooth_n, fn, smoothstep(0.25, 0.55, dot(fn, smooth_n)));
}
