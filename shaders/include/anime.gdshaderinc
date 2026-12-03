// Anime art style (experimental, Settings.anime_style): shared palette + cel lighting.
// Used by the anime tree / bush leaves and trunks, and by grass.gdshader / terrain.gdshader when their
// `anime` instance uniform is on (home island + Green Valley A only). Needs painterly.gdshaderinc first.

// lush, saturated meadow greens (Ghibli-ish): deep shade -> sunny yellow-green (the home / Green Valley palette;
// other biomes pass their own base colour to an_grass_color)
const vec3 AN_GRASS_DEEP = vec3(0.06, 0.24, 0.16);
const vec3 AN_GRASS_MID = vec3(0.2, 0.47, 0.18);
const vec3 AN_GRASS_SUN = vec3(0.47, 0.67, 0.18);
const vec3 AN_GRASS_TIP = vec3(0.7, 0.8, 0.3);
const vec3 AN_SHADE = vec3(0.28, 0.40, 0.62);     // shadows lean blue, never black

// Big soft colour fields over the ground, shared by terrain + grass so they melt together.
vec3 an_grass_color(vec2 xz, vec3 base) {
	// only big, gentle fields (the small-scale noise read as speckle across thousands of blades);
	// `base` = the biome's grass colour (AnimeStyle.GRASS_BASE): sunny patches lean a little warmer
	float n = ph_fbm(xz * 0.028);
	vec3 c = mix(base * 0.92, base * 1.04, smoothstep(0.3, 0.7, n));
	c = mix(c, base * vec3(1.35, 1.28, 0.95) + vec3(0.04, 0.03, 0.0), smoothstep(0.62, 0.85, n) * 0.45);
	return c;
}

// Seasons (scripts/core/season.gd sets these): only on the home island (each land keeps its own climate).
global uniform vec4 season_leaf;          // the colour leaves turn (rgb); a = how far
global uniform vec4 season_leaf2;         // a second colour, mixed per tree (autumn reds / golds, white blossom)
global uniform vec4 season_leaf3;         // a third (spring's fresh green, autumn's red...): each tree picks along the three
global uniform float season_leaf_share;   // the share of trees that turn (spring: some blossom; autumn: all)
global uniform vec4 season_grass;         // grass / ground tint (rgb), a = how far
global uniform float season_snow;         // snow lying on the ground
global uniform vec3 home_center;
global uniform float home_radius;         // 0 = no home island loaded

float an_home(vec2 xz) {
	return home_radius <= 0.0 ? 0.0 : 1.0 - smoothstep(home_radius, home_radius + 8.0, length(xz - home_center.xz));
}

// grass / ground colour in this season (same brightness, the season's hue)
vec3 an_season_ground(vec3 c, vec2 xz) {
	float h = an_home(xz) * season_grass.a;
	if (h <= 0.0) {
		return c;
	}
	float lum = dot(c, vec3(0.3, 0.59, 0.11));
	return mix(c, season_grass.rgb * (lum / 0.36), h);
}

// a tree's leaves in this season: `tree` = the tree's origin (picks whether it turns and which colour)
vec3 an_season_leaf(vec3 c, vec3 tree) {
	float h = an_home(tree.xz) * season_leaf.a;
	if (h <= 0.0) {
		return c;
	}
	float r = fract(sin(dot(tree.xz, vec2(12.9898, 78.233))) * 43758.5453);
	if (r > season_leaf_share) {
		return c;
	}
	float t = fract(r * 7.31);
	vec3 target = t < 0.5 ? mix(season_leaf.rgb, season_leaf2.rgb, t * 2.0) : mix(season_leaf2.rgb, season_leaf3.rgb, (t - 0.5) * 2.0);
	float lum = dot(c, vec3(0.3, 0.59, 0.11));
	return mix(c, target * clamp(lum / 0.4, 0.75, 1.3), h);
}

// Cel lighting: one soft terminator, crisp-ish cast shadows, blue shadow fill. Call inside light().
vec3 an_light(vec3 normal, vec3 light_dir, vec3 light_color, float attenuation, float fill, float softness, bool directional) {
	vec3 c = light_color / PI;
	if (!directional) {
		return c * attenuation * smoothstep(-0.1, 0.4, dot(normal, light_dir));
	}
	float band = smoothstep(-softness, softness, dot(normal, light_dir) - 0.05);
	float lit = band * smoothstep(0.3, 0.7, attenuation);
	return c * lit + c * AN_SHADE * (1.0 - lit) * fill;
}
