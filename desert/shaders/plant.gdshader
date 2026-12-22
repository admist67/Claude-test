shader_type spatial;
render_mode cull_disabled;
#include "haze.gdshaderinc"
#include "baked_sun.gdshaderinc"
#include "vehicle_shadow.gdshaderinc"

uniform vec4 albedo : source_color;
uniform vec4 tip : source_color;

varying vec3 world_pos;
varying float up;
varying float sun_visible;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	sun_visible = baked_sun(world_pos.xz) * vehicle_shade(world_pos);
	up = clamp(VERTEX.y * 2.2, 0.0, 1.0);
	NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), 0.45));
}

void fragment() {
	ALBEDO = mix(albedo.rgb * 0.6, tip.rgb, up);
	ROUGHNESS = 0.9;
	SPECULAR = 0.15;
	AO = mix(0.45, 1.0, up) * (0.5 + 0.5 * sun_visible);
	FOG = haze(world_pos, CAMERA_POSITION_WORLD);
}

void light() {
	float shade = ATTENUATION * (LIGHT_IS_DIRECTIONAL ? sun_visible : 1.0);
	float lit = max(dot(NORMAL, LIGHT), 0.0) + max(-dot(NORMAL, LIGHT), 0.0) * 0.55 * up;
	DIFFUSE_LIGHT += lit * shade * LIGHT_COLOR / PI;
}
