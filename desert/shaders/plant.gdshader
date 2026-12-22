shader_type spatial;
render_mode cull_disabled;
#include "haze.gdshaderinc"

uniform vec4 albedo : source_color;
uniform vec4 tip : source_color;

varying vec3 world_pos;
varying float up;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	up = clamp(VERTEX.y * 2.2, 0.0, 1.0);
	NORMAL = normalize(mix(NORMAL, vec3(0.0, 1.0, 0.0), 0.45));
}

void fragment() {
	ALBEDO = mix(albedo.rgb * 0.6, tip.rgb, up);
	BACKLIGHT = tip.rgb * 0.55 * up;
	ROUGHNESS = 0.9;
	SPECULAR = 0.15;
	AO = mix(0.45, 1.0, up);
	FOG = haze(world_pos, CAMERA_POSITION_WORLD);
}
