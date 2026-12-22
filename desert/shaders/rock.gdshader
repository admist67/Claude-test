shader_type spatial;
// Layered sandstone, no UVs: world-space projection. Vertex colour = occlusion.
#include "haze.gdshaderinc"
#include "biomes.gdshaderinc"
#include "baked_sun.gdshaderinc"
#include "vehicle_shadow.gdshaderinc"
#include "ground_height.gdshaderinc"

uniform vec4 dust_color[4] : source_color;
uniform sampler2D rock_map : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D noise_map : repeat_enable, filter_linear_mipmap;
uniform float texture_size = 5.0;
uniform float band_height = 7.0;
uniform bool in_shade = false;         // small stones take the shadow baked on the ground
uniform sampler2D sun_map : filter_nearest, repeat_disable, hint_default_white;

instance uniform int sun_first = 0;    // where this landmark starts in sun_map, a pixel a vertex

varying vec3 world_pos;
varying vec3 world_normal;
varying float sun_visible;
varying float sun_here;

// Metres of a landmark's foot that bend down to a falling slope; DesertSolid does the same.
const float FOOT = 10.0;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	if (!in_shade && VERTEX.y < FOOT) {
		float hangs = max(world_pos.y - height_at(world_pos.xz) + 1.0, 0.0);
		float drop = hangs * (1.0 - smoothstep(0.0, FOOT, VERTEX.y));
		world_pos.y -= drop;
		VERTEX.y -= drop / length(MODEL_MATRIX[1].xyz);
	}
	if (in_shade) {
		sun_visible = baked_sun(world_pos.xz);
	} else {
		int pixel = sun_first + VERTEX_ID;
		sun_visible = texelFetch(sun_map, ivec2(pixel % 4096, pixel / 4096), 0).r;
	}
	world_normal = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}

void fragment() {
	vec3 n = normalize(world_normal);
	vec3 w = pow(abs(n), vec3(5.0));
	w /= w.x + w.y + w.z;
	vec3 q = world_pos / texture_size;
	// A side that is hardly seen is not read.
	vec4 tx = vec4(0.5, 0.5, 0.5, 1.0);
	vec4 ty = tx;
	vec4 tz = tx;
	if (w.x > 0.02) {
		tx = texture(rock_map, q.zy);
	}
	if (w.y > 0.02) {
		ty = texture(rock_map, q.xz);
	}
	if (w.z > 0.02) {
		tz = texture(rock_map, q.xy);
	}
	vec4 big = texture(rock_map, vec2(q.x + q.z, q.y) * 0.17);
	vec3 bump = vec3(0.0, (tx.y - 0.5), (tx.x - 0.5)) * w.x + vec3(ty.x - 0.5, 0.0, ty.y - 0.5) * w.y
			+ vec3(tz.x - 0.5, tz.y - 0.5, 0.0) * w.z;
	vec3 nn = normalize(n + bump * 0.95);
	float height = dot(vec3(tx.b, ty.b, tz.b), w);
	float crack = dot(vec3(tx.a, ty.a, tz.a), w);

	float wobble = texture(noise_map, world_pos.xz / 90.0).r * 3.0 + texture(noise_map, world_pos.xz / 14.0).g * 0.7;
	float y = world_pos.y / band_height + wobble * 0.35;
	float s1 = texture(noise_map, vec2(0.13, y * 0.21)).g;
	float s2 = texture(noise_map, vec2(0.71, y * 0.83)).b;
	vec4 biome = biome_weights(world_pos.xz);
	vec3 rock = mix(blend4(band_a, biome), blend4(band_b, biome), smoothstep(0.38, 0.62, s1));
	rock = mix(rock, blend4(band_c, biome), smoothstep(0.60, 0.74, s2) * 0.75);
	rock *= 0.72 + height * 0.42 + (big.b - 0.5) * 0.35;
	rock *= mix(0.72, 1.0, crack);
	// Streaks run down the walls
	float streak = texture(noise_map, vec2((world_pos.x + world_pos.z) / 11.0, world_pos.y / 120.0)).g;
	rock *= mix(1.0, 0.78, smoothstep(0.55, 0.75, streak) * (1.0 - w.y));

	float dusty = smoothstep(0.55, 0.86, nn.y + (height - 0.5) * 0.35);
	ALBEDO = mix(rock, blend4(dust_color, biome), dusty * 0.8);
	NORMAL = normalize((VIEW_MATRIX * vec4(nn, 0.0)).xyz);
	ROUGHNESS = 0.92;
	SPECULAR = 0.2;
	AO = COLOR.r * COLOR.r;
	if (in_shade) {
		// Lies on dusty ground at the bottom of the same shade: darker than a cliff in the open.
		AO *= 0.35 + 0.65 * sun_visible;
		ALBEDO *= 0.78;
	}
	AO_LIGHT_AFFECT = 0.25;
	sun_here = sun_visible * vehicle_shade(world_pos);
	FOG = haze(world_pos, CAMERA_POSITION_WORLD);
}

void light() {
	float shade = ATTENUATION * (LIGHT_IS_DIRECTIONAL ? sun_here : 1.0);
	DIFFUSE_LIGHT += max(dot(NORMAL, LIGHT), 0.0) * shade * LIGHT_COLOR / PI;
}
