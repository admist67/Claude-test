shader_type spatial;
// Any car part: plain colour + baked occlusion + a layer of desert dust. The suspension bends with
// the wheels and the driver's hands follow the steering wheel right here, without bones.
#include "haze.gdshaderinc"

uniform vec4 albedo : source_color = vec4(1.0);
uniform vec4 dust_color : source_color;
uniform vec4 glow : source_color = vec4(0.0);
uniform float glow_energy = 0.0;
uniform float roughness = 0.6;
uniform float metallic = 0.0;
uniform float dust = 0.5;
uniform sampler2D noise_map : repeat_enable, filter_linear_mipmap;
uniform int role = 0;                 // 1 suspension, 2 driver
uniform vec3 wheel_center = vec3(-0.29, 0.915, -0.20);
uniform vec3 wheel_axis = vec3(0.0, 0.469, 0.883);

instance uniform float sun_visible = 1.0;
instance uniform vec4 travel = vec4(0.0);   // front left, front right, rear left, rear right
instance uniform float hands = 0.0;

varying vec3 local_pos;
varying vec3 local_normal;
varying vec3 world_pos;

float arm_share(vec3 p) {
	float side = abs(p.x);
	if (p.z < 0.0) {
		return clamp((side - 0.24) / 0.42, 0.0, 1.0) * (1.0 - clamp((p.y - 0.42) / 0.42, 0.0, 1.0) * step(side, 0.6));
	}
	float along = clamp((p.z - 0.5) / 0.62, 0.0, 1.0);
	return min(clamp((side - 0.16) / 0.42, 0.0, 1.0), along) * (1.0 - clamp((p.y - 0.47) / 0.55, 0.0, 1.0));
}

void vertex() {
	local_pos = VERTEX;
	local_normal = NORMAL;
	if (role == 1) {
		float lift = VERTEX.z < 0.0 ? (VERTEX.x < 0.0 ? travel.x : travel.y) : (VERTEX.x < 0.0 ? travel.z : travel.w);
		VERTEX.y += lift * arm_share(VERTEX);
	} else if (role == 2) {
		vec3 q = VERTEX - wheel_center;
		float a = hands * smoothstep(0.44, 0.22, length(q)) * smoothstep(0.79, 0.85, VERTEX.y);
		q = q * cos(a) + cross(wheel_axis, q) * sin(a) + wheel_axis * dot(wheel_axis, q) * (1.0 - cos(a));
		VERTEX = wheel_center + q;
	}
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

void light() {
	float shade = ATTENUATION * (LIGHT_IS_DIRECTIONAL ? sun_visible : 1.0);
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
