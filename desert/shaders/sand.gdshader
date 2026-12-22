shader_type spatial;
render_mode cull_disabled;
// Desert ground. Vertex colour: r baked sun shadow, g occlusion, b hard clay, a ripple strength.
#include "haze.gdshaderinc"
#include "biomes.gdshaderinc"

uniform vec4 sand_light[4] : source_color;
uniform vec4 sand_deep[4] : source_color;
uniform vec4 clay_color[4] : source_color;
uniform sampler2D rock_map : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D ripple_map : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grain_map : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D clay_map : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D noise_map : repeat_enable, filter_linear_mipmap;
uniform sampler2D track_map : repeat_disable, filter_linear_mipmap_anisotropic;
uniform vec4 track_rect;
uniform float wind_angle;
uniform float ripple_strength = 1.0;
uniform float glitter = 0.4;

varying vec3 world_pos;
varying vec3 world_normal;
varying float sun_visible;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = NORMAL;
	sun_visible = COLOR.r;
}

vec2 turn(vec2 p, float a) {
	return vec2(cos(a) * p.x + sin(a) * p.y, -sin(a) * p.x + cos(a) * p.y);
}

void fragment() {
	vec2 p = world_pos.xz;
	float dist = length(VERTEX);
	vec3 macro = vec3(texture(noise_map, p / 310.0).r, texture(noise_map, p / 47.0).g, texture(noise_map, p / 9.0).b);

	// Ripples lie across the wind; two scales swap places so the tile never shows.
	float a = wind_angle + (macro.r - 0.5) * 0.35;
	vec4 r1 = texture(ripple_map, turn(p, wind_angle) / 4.0);
	vec4 r2 = texture(ripple_map, turn(p, wind_angle + 0.16) / 6.3 + 0.37);
	float pick = smoothstep(0.42, 0.58, macro.g);
	vec3 rip = mix(r1.rgb, r2.rgb, pick);
	vec2 slope = turn((rip.xy - 0.5) * 2.0, -mix(wind_angle, wind_angle + 0.16, pick));
	float rs = COLOR.a * ripple_strength * (0.45 + macro.g * 0.9);

	vec3 grain = texture(grain_map, p * 0.9).rgb;
	vec2 grain_slope = (grain.xy - 0.5) * 2.0 * (1.0 - smoothstep(4.0, 26.0, dist));

	vec4 clay = texture(clay_map, p / 3.0 + macro.xy * 0.02);
	float hard = smoothstep(0.30, 0.62, COLOR.b + (macro.b - 0.5) * 0.7 + (macro.g - 0.5) * 0.5);

	vec4 track = texture(track_map, (p - track_rect.xy) / track_rect.zw);
	float worn = track.a * (1.0 - hard * 0.75);

	vec2 detail = mix(slope * rs, (clay.xy - 0.5) * 2.0, hard) * (1.0 - worn) + grain_slope * 0.55;
	detail += (track.xy - 0.5) * 2.0 * (1.0 - hard * 0.8);
	vec3 n = normalize(world_normal + vec3(detail.x, 0.0, detail.y));

	vec4 biome = biome_weights(p);
	vec3 sand = mix(blend4(sand_deep, biome), blend4(sand_light, biome), smoothstep(0.15, 0.85, macro.r * 0.55 + macro.g * 0.45));
	sand *= 1.0 + (rip.b - 0.5) * 0.30 * rs * (1.0 - smoothstep(30.0, 90.0, dist));
	sand *= 0.93 + grain.b * 0.14;
	vec3 ground = blend4(clay_color, biome) * (0.80 + clay.a * 0.28 + (macro.b - 0.5) * 0.25) * mix(0.55, 1.0, clay.b);
	vec3 base = mix(sand, ground, hard);
	base = mix(base, base * (0.62 + track.b * 0.62), worn);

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

	ALBEDO = base;
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = 0.94;
	SPECULAR = 0.18;
	AO = COLOR.g;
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
