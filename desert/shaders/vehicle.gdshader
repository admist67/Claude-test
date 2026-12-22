shader_type spatial;
// Any car part: plain colour + baked occlusion + a layer of desert dust.
#include "haze.gdshaderinc"

uniform vec4 albedo : source_color = vec4(1.0);
uniform vec4 dust_color : source_color;
uniform vec4 glow : source_color = vec4(0.0);
uniform float glow_energy = 0.0;
uniform float roughness = 0.6;
uniform float metallic = 0.0;
uniform float dust = 0.5;
uniform sampler2D noise_map : repeat_enable, filter_linear_mipmap;

varying vec3 local_pos;
varying vec3 local_normal;
varying vec3 world_pos;

void vertex() {
	local_pos = VERTEX;
	local_normal = NORMAL;
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float n = texture(noise_map, local_pos.zy * 0.9 + local_pos.x * 0.6).g * 0.6 + texture(noise_map, local_pos.xz * 2.3).b * 0.4;
	float up = clamp(normalize(local_normal).y, 0.0, 1.0);
	float low = 1.0 - smoothstep(0.15, 1.0, local_pos.y);
	float amount = clamp((up * 0.55 + low * 0.55 + (1.0 - COLOR.r) * 0.5) * dust + (n - 0.5) * 0.9 * dust, 0.0, 0.92);
	ALBEDO = mix(albedo.rgb, dust_color.rgb, amount);
	METALLIC = metallic * (1.0 - amount);
	ROUGHNESS = mix(roughness, 0.95, amount);
	AO = COLOR.r;
	AO_LIGHT_AFFECT = 0.15;
	EMISSION = glow.rgb * glow_energy;
	FOG = haze(world_pos, CAMERA_POSITION_WORLD);
}
