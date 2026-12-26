shader_type spatial;
render_mode cull_disabled, specular_disabled;
#include "res://materials/foliage_light.gdshaderinc"
#include "res://materials/shard_vertex.gdshaderinc"

void vertex() {
	float soot;
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX += vec3(sin(TIME * 1.3 + world.x + world.z), 0.0, cos(TIME * 1.1 + world.z)) * 0.03 * UV.y;
	fly(VERTEX, NORMAL, TANGENT, CUSTOM0, soot);
	VERTEX += shiver(MODEL_MATRIX, VERTEX, CUSTOM0.x, TIME);
	tone = COLOR.g * (1.0 - soot * 0.8);
}
