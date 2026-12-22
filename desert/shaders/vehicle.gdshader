shader_type spatial;
// A whole vehicle part in one draw: UV.x picks a palette column. Vertex colour: r occlusion,
// g convex edges, where the paint rubs off.
#include "haze.gdshaderinc"
#include "baked_sun.gdshaderinc"
#include "vehicle_bend.gdshaderinc"

uniform vec4 colors[24] : source_color;
uniform vec4 traits[24];              // roughness, metallic, how much dust stays, paint 0/1
uniform vec4 glows[24];               // light of its own; a = 1 only while braking
uniform vec4 dust_color : source_color;
uniform sampler2D noise_map : repeat_enable, filter_linear_mipmap;
uniform float ground_height = 0.0;
uniform float braking = 0.0;
global uniform mat4 vehicle_shadow;
uniform sampler2D vehicle_map : filter_linear, repeat_disable, hint_default_black;

const vec2 DISC[5] = {vec2(0.0), vec2(0.003, 0.001), vec2(-0.001, 0.003), vec2(-0.003, -0.001), vec2(0.001, -0.003)};

varying vec3 local_pos;
varying vec3 local_normal;
varying vec3 world_pos;
varying vec3 world_normal;
varying float sun_visible;
varying float sun_here;
varying flat vec4 tone;
varying flat vec4 trait;
varying flat vec3 glow;

// The vehicle shading itself.
float self_shade(vec3 p, vec3 n) {
	vec3 q = (vehicle_shadow * vec4(p + n * 0.02, 1.0)).xyz;
	float hidden = 0.0;
	for (int i = 0; i < 5; i++) {
		hidden += clamp((textureLod(vehicle_map, q.xy + DISC[i], 0.0).r - q.z - 0.0022) * 220.0, 0.0, 1.0);
	}
	return 1.0 - hidden * 0.2;
}

void vertex() {
	int column = int(UV.x * 32.0);
	tone = colors[column];
	trait = traits[column];
	glow = glows[column].rgb * mix(1.0, 0.25 + braking * 2.2, glows[column].a);
	local_pos = VERTEX;
	local_normal = NORMAL;
	VERTEX = bend(VERTEX);
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = MODEL_NORMAL_MATRIX * NORMAL;
	// A dune's shadow climbs the body: follow the sun ray down to the ground, where it is baked.
	sun_visible = baked_sun(world_pos.xz - sun_direction.xz / sun_direction.y * (world_pos.y - ground_height));
}

void fragment() {
	vec3 n0 = normalize(local_normal);
	float n = texture(noise_map, local_pos.zy * 0.9 + local_pos.x * 0.6).g * 0.6 + texture(noise_map, local_pos.xz * 2.3).b * 0.4;
	float fine = texture(noise_map, local_pos.yz * 3.7 + local_pos.x * 2.9).b;
	float up = clamp(n0.y, 0.0, 1.0);
	float low = 1.0 - smoothstep(0.15, 1.0, local_pos.y);
	float amount = clamp((up * 0.55 + low * 0.6 + (1.0 - COLOR.r) * 0.5) * trait.z + (n - 0.5) * 0.9 * trait.z, 0.0, 0.92);
	float bare = smoothstep(0.50, 0.62, COLOR.g * 0.75 + (fine - 0.5) * 0.9 + (n - 0.5) * 0.4) * trait.w;
	vec3 base = tone.rgb * (0.94 + fine * 0.12);
	base = mix(base, vec3(0.16, 0.15, 0.145), bare);
	ALBEDO = mix(base, dust_color.rgb * (0.85 + fine * 0.2), amount);
	METALLIC = mix(trait.y, 0.75, bare) * (1.0 - amount);
	ROUGHNESS = mix(mix(trait.x, 0.45, bare) + (fine - 0.5) * 0.12, 0.95, amount);
	AO = COLOR.r;
	AO_LIGHT_AFFECT = 0.1;
	EMISSION = glow;
	sun_here = sun_visible * self_shade(world_pos, normalize(world_normal));
	FOG = haze(world_pos, CAMERA_POSITION_WORLD);
}

void light() {
	float shade = ATTENUATION * (LIGHT_IS_DIRECTIONAL ? sun_here : 1.0);
	float lit = max(dot(NORMAL, LIGHT), 0.0);
	DIFFUSE_LIGHT += lit * shade * LIGHT_COLOR * (1.0 - METALLIC) / PI;
	vec3 h = normalize(LIGHT + VIEW);
	float a = max(ROUGHNESS * ROUGHNESS, 0.02);
	float nh = max(dot(NORMAL, h), 0.0);
	float d = a / max(nh * nh * (a * a - 1.0) + 1.0, 0.0001);
	vec3 f0 = mix(vec3(0.04), ALBEDO, METALLIC);
	vec3 f = f0 + (1.0 - f0) * pow(1.0 - max(dot(LIGHT, h), 0.0), 5.0);
	SPECULAR_LIGHT += min(d * d / PI * 0.25, 40.0) * f * lit * shade * LIGHT_COLOR;
}
