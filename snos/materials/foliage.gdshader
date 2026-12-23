shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha, specular_disabled;
#include "res://materials/foliage_light.gdshaderinc"

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX += vec3(sin(TIME * 1.3 + world.x + world.z), 0.0, cos(TIME * 1.1 + world.z)) * 0.03 * UV.y;
	tone = COLOR.g;
}
