shader_type spatial;
// Desert ground: flat patches lifted by the baked height map. relief_map: rg normal, b sun shadow,
// a occlusion. surface_map: r hard clay, g ripple strength.
#include "haze.gdshaderinc"
#include "biomes.gdshaderinc"
#include "vehicle_shadow.gdshaderinc"
#include "ground_height.gdshaderinc"

uniform vec4 sand_light[4] : source_color;
uniform vec4 sand_deep[4] : source_color;
uniform vec4 clay_color[4] : source_color;
uniform sampler2D rock_map : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D ripple_map : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain_map : repeat_enable, filter_linear_mipmap;
uniform sampler2D clay_map : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D noise_map : repeat_enable, filter_linear_mipmap;
uniform sampler2D relief_map : repeat_disable, filter_linear_mipmap;
uniform sampler2D surface_map : repeat_disable, filter_linear_mipmap;
uniform vec3 lod_eye;                 // x, height above ground, z
uniform float lod_reach = 96.0;       // how far a level goes, in its own cells
uniform float wind_angle = 0.5585;
uniform float ripple_strength = 1.0;
uniform float glitter = 0.4;

varying vec3 world_pos;
varying float sun_visible;

void vertex() {
	float cell = MODEL_MATRIX[0][0];
	vec2 p = MODEL_MATRIX[3].xz + VERTEX.xz * cell;
	float far = length(vec3(p.x, 0.0, p.y) - vec3(lod_eye.x, -lod_eye.y, lod_eye.z)) / (cell * lod_reach);
	p -= fract(VERTEX.xz * 0.5) * 2.0 * cell * clamp((far - 0.76) / 0.21, 0.0, 1.0);
	world_pos = vec3(p.x, height_at(p), p.y);
	VERTEX = vec3((p.x - MODEL_MATRIX[3].x) / cell, world_pos.y, (p.y - MODEL_MATRIX[3].z) / cell);
	NORMAL = vec3(0.0, 1.0, 0.0);
}

vec2 turn(vec2 p, float a) {
	return vec2(cos(a) * p.x + sin(a) * p.y, -sin(a) * p.x + cos(a) * p.y);
}

void fragment() {
	vec2 p = world_pos.xz;
	float dist = length(VERTEX);
	vec2 inside = 1.0 - 2.0 * step(vec2(HALF), abs(p));
	vec2 map_uv = (sign(p) * mix(2.0 * HALF - abs(p), abs(p), inside * 0.5 + 0.5) + HALF) / (2.0 * HALF) + 0.5 / 2048.0;
	vec4 relief = texture(relief_map, map_uv);
	vec4 surface = texture(surface_map, map_uv);
	vec3 world_normal = vec3((relief.xy * 2.0 - 1.0) * inside, 0.0).xzy;
	world_normal.y = sqrt(max(1.0 - dot(world_normal.xz, world_normal.xz), 0.05));
	sun_visible = relief.b * vehicle_shade(world_pos);
	vec3 macro = vec3(texture(noise_map, p / 310.0).r, texture(noise_map, p / 47.0).g, texture(noise_map, p / 9.0).b);

	float hard = smoothstep(0.30, 0.62, surface.r + (macro.b - 0.5) * 0.7 + (macro.g - 0.5) * 0.5);

	// Ripples lie across the wind; two scales swap places so the tile never shows. Each picture is
	// read only where it is seen: the ground fills most of the screen. At the border its share is under
	// a hundredth, so a wrong mip there does not show.
	float pick = smoothstep(0.42, 0.58, macro.g);
	vec3 rip = vec3(0.5);
	if (hard < 0.99 && pick < 0.99) {
		rip = texture(ripple_map, turn(p, wind_angle) / 4.0).rgb;
	}
	if (hard < 0.99 && pick > 0.01) {
		rip = mix(rip, texture(ripple_map, turn(p, wind_angle + 0.16) / 6.3 + 0.37).rgb, pick);
	}
	vec2 slope = turn((rip.xy - 0.5) * 2.0, -mix(wind_angle, wind_angle + 0.16, pick));
	float rs = surface.g * ripple_strength * (0.45 + macro.g * 0.9);

	vec3 grain = texture(grain_map, p * 0.9).rgb;
	vec2 grain_slope = (grain.xy - 0.5) * 2.0 * (1.0 - smoothstep(4.0, 26.0, dist));

	vec4 clay = vec4(0.5, 0.5, 1.0, 0.5);
	if (hard > 0.01) {
		clay = texture(clay_map, p / 3.0 + macro.xy * 0.02);
	}

	vec2 detail = mix(slope * rs, (clay.xy - 0.5) * 2.0, hard) + grain_slope * 0.55;
	vec3 n = normalize(world_normal + vec3(detail.x, 0.0, detail.y));

	vec4 biome = biome_weights(p);
	vec3 sand = mix(blend4(sand_deep, biome), blend4(sand_light, biome), smoothstep(0.15, 0.85, macro.r * 0.55 + macro.g * 0.45));
	sand *= 1.0 + (rip.b - 0.5) * 0.30 * rs * (1.0 - smoothstep(30.0, 90.0, dist));
	sand *= 0.93 + grain.b * 0.14;
	vec3 ground = blend4(clay_color, biome) * (0.80 + clay.a * 0.28 + (macro.b - 0.5) * 0.25) * mix(0.55, 1.0, clay.b);
	vec3 base = mix(sand, ground, hard);

	// Walls too steep for sand are bare layered rock.
	float cliff = smoothstep(0.80, 0.68, world_normal.y + (macro.b - 0.5) * 0.12) * smoothstep(0.15, 0.5, biome.y);
	if (cliff > 0.01) {
		vec2 side = abs(world_normal.x) > abs(world_normal.z) ? world_pos.zy : world_pos.xy;
		vec4 stone = texture(rock_map, side / 5.0);
		float layer = texture(noise_map, vec2(0.13, (world_pos.y / 7.0 + macro.r) * 0.21)).g;
		float thin = texture(noise_map, vec2(0.71, (world_pos.y / 7.0 + macro.r) * 0.83)).b;
		vec3 wall = mix(blend4(band_a, biome), blend4(band_b, biome), smoothstep(0.38, 0.62, layer));
		wall = mix(wall, blend4(band_c, biome), smoothstep(0.58, 0.72, thin) * 0.8) * (0.62 + stone.b * 0.6);
		base = mix(base, wall * mix(0.7, 1.0, stone.a), cliff);
		n = normalize(mix(n, world_normal + vec3(stone.x - 0.5, stone.y - 0.5, stone.x - 0.5) * 0.9, cliff));
	}

	// Sand creeping with the wind, only on loose ground.
	vec2 creep = turn(p, wind_angle);
	float veil = texture(noise_map, vec2(creep.x / 13.0 - TIME * 0.42, creep.y / 2.6)).b * texture(noise_map, vec2(creep.x / 61.0 - TIME * 0.09, creep.y / 24.0)).g;
	veil = smoothstep(0.26, 0.46, veil) * (1.0 - hard) * (1.0 - smoothstep(25.0, 110.0, dist));
	base = mix(base, sand * 1.16, veil * 0.55);

	ALBEDO = base;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = 0.94;
	SPECULAR = 0.18;
	AO = relief.a * vehicle_contact(world_pos);
	AO_LIGHT_AFFECT = 0.0;
	EMISSION = vec3(0.0);
	FOG = haze(world_pos, CAMERA_POSITION_WORLD);
}

void light() {
	float shade = LIGHT_IS_DIRECTIONAL ? sun_visible : 1.0;
	float lit = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	// Loose sand is rough: it stays bright at grazing angles and glows a little against the sun.
	float soft = mix(lit, pow(lit, 0.62), 0.6);
	float forward = pow(clamp(dot(-VIEW, LIGHT), 0.0, 1.0), 4.0) * 0.22 * smoothstep(0.0, 0.25, lit);
	DIFFUSE_LIGHT += (soft + forward) * ATTENUATION * shade * LIGHT_COLOR / PI;
	vec3 h = normalize(LIGHT + VIEW);
	SPECULAR_LIGHT += pow(clamp(dot(NORMAL, h), 0.0, 1.0), 26.0) * glitter * 0.10 * lit * ATTENUATION * shade * LIGHT_COLOR;
}
