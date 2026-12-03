// Instanced grass / flower clumps. Vertex colour: R = height (0 root -> 1 tip), G = random,
// B = flower head mask. Shaded with the ground normal so clumps melt into the terrain.
// Look (Genshin-style fields): blades are "combed" in one direction, big rolling gusts
// travel across the field and bent blades catch a bright sheen.
// Perf: ground colour is baked per instance (INSTANCE_CUSTOM.a > 0.5) on the CPU.
shader_type spatial;
render_mode cull_disabled, specular_disabled, world_vertex_coords;

#include "res://shaders/include/painterly.gdshaderinc"
#include "res://shaders/include/anime.gdshaderinc"

// Anime art style (set per field by ScatterField when Settings.anime_style is on there): lush cel-shaded
// meadow -- the root->tip gradient + world-noise colour fields of the "stylized grass" approach, with a
// bright sunny tip and soft blue shade.
instance uniform float anime = 0.0;
instance uniform vec3 anime_base = vec3(0.2, 0.47, 0.18);    // the biome's grass colour (AnimeStyle.GRASS_BASE)

uniform vec3 shadow_tint : source_color = vec3(0.45, 0.55, 0.85);
uniform vec3 tip_warm : source_color = vec3(1.0, 1.0, 0.9);
uniform float tip_brightness = 1.0;
uniform float root_darkness = 0.5;
uniform float wind_amp = 0.22;
uniform float comb = 0.16;          // static lean along the wind direction
uniform float gust_scale = 0.055;   // size of the rolling wind waves
uniform float gust_speed = 1.6;
uniform float sheen = 0.22;          // brightening of blades bent by gusts
uniform float push_radius = 0.9;
uniform float push_strength = 0.45;
uniform float shadow_fill : hint_range(0.0, 1.0) = 0.32;
uniform bool use_instance_color = false;
uniform vec3 head_color : source_color = vec3(0.98, 0.9, 0.45);
// Elias' house: this scene's sky light is brighter than Driftholm's, so tone the blades down a little
uniform float albedo_mul = 0.45;
uniform vec3 albedo_tint = vec3(1.0, 1.0, 0.5);

varying float v_h;
varying float v_head;
varying vec3 v_inst;
varying vec3 v_ground;
varying float v_gust;

void vertex() {
	vec3 wpos = VERTEX;  // world_vertex_coords
	vec2 origin = MODEL_MATRIX[3].xz;
	float h = COLOR.r;
	float bend = h * h;
	// travelling gust waves (one noise lookup per vertex, sampled at the clump origin)
	float gust = ph_noise(origin * gust_scale - wind_dir * wind_time * gust_speed * 0.12);
	gust = smoothstep(0.35, 0.85, gust);
	float flutter = sin(wind_time * 3.1 + dot(origin, vec2(0.7, 0.4)) + COLOR.g * 6.28) * 0.12;
	vec2 w = wind_dir * (comb + wind_strength * wind_amp * (0.25 + gust * 1.3 + flutter)) * bend;
	wpos.xz += w;
	wpos.y -= length(w) * 0.45;
	// gentle push away from the player
	vec2 d = wpos.xz - player_pos.xz;
	float dist = length(d);
	float push = (1.0 - smoothstep(0.0, push_radius, dist)) * bend * step(abs(wpos.y - player_pos.y), 1.5);
	wpos.xz += normalize(d + vec2(0.0001)) * push * push_strength;
	wpos.y -= push * 0.18;
	VERTEX = wpos;
	v_h = h;
	v_head = COLOR.b;
	v_gust = gust * wind_strength;
	v_inst = (use_instance_color && INSTANCE_CUSTOM.a > 0.0) ? INSTANCE_CUSTOM.rgb : head_color;
	if (anime > 0.5 && !use_instance_color) {
		v_ground = an_season_ground(an_grass_color(origin, anime_base), origin);
	} else if (!use_instance_color && INSTANCE_CUSTOM.a > 0.5) {
		v_ground = INSTANCE_CUSTOM.rgb;
	} else {
		v_ground = ph_grass_color(origin);
	}
}

void fragment() {
	vec3 ground = v_ground;
	vec3 tip = ground * tip_brightness * tip_warm;
	vec3 c = mix(ground * root_darkness, tip, smoothstep(0.0, 1.0, v_h));
	// bent blades show their lighter, sun-facing side
	c = mix(c, c * (1.0 + sheen) + vec3(0.02, 0.04, 0.0), v_gust * smoothstep(0.3, 1.0, v_h));
	if (use_instance_color && v_head > 0.5) {
		c = v_inst;
	}
	if (anime > 0.5) {
		// deep roots -> ground colour -> sunny yellow-green tips (the blade gradient), a touch of sheen
		// calm blades: roots only a little darker than the field, a soft sunny tip, faint gust sheen -- the field
		// reads as one painted surface instead of thousands of light / dark specks
		c = mix(ground * 0.8, ground, smoothstep(0.0, 0.5, v_h));
		c = mix(c, min(ground * 1.32 + vec3(0.06, 0.06, 0.02), vec3(1.0)), smoothstep(0.7, 1.0, v_h) * 0.55);
		c = mix(c, c * 1.05, v_gust * smoothstep(0.4, 1.0, v_h));
		if (use_instance_color && v_head > 0.5) {
			c = v_inst;
		}
	} else {
		c = mix(c, mix(ground * 0.82, ground * 1.02, step(0.45, v_h)), lowpoly);
	}
	c *= 1.0 - rain_wetness * 0.15;
	ALBEDO = (use_instance_color && v_head > 0.5) ? c * 0.9 : c * albedo_mul * albedo_tint;
	NORMAL = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	AO = mix(anime > 0.5 ? 0.9 : 0.45, 1.0, v_h);
	AO_LIGHT_AFFECT = 0.0;
}

void light() {
	if (anime > 0.5) {
		DIFFUSE_LIGHT += an_light(NORMAL, LIGHT, LIGHT_COLOR, ATTENUATION, 0.55, 0.35, LIGHT_IS_DIRECTIONAL);
	} else {
		DIFFUSE_LIGHT += ph_light(NORMAL, LIGHT, LIGHT_COLOR, ATTENUATION, shadow_tint, 0.6, shadow_fill, LIGHT_IS_DIRECTIONAL);
	}
}
