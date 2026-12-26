shader_type spatial;
render_mode cull_disabled, depth_draw_never;
#include "res://materials/shard_vertex.gdshaderinc"

void vertex() {
	float soot;
	fly(VERTEX, NORMAL, TANGENT, CUSTOM0, soot);
	VERTEX += shiver(MODEL_MATRIX, VERTEX, CUSTOM0.x, TIME);
}

void fragment() {
	float rim = pow(1.0 - abs(dot(NORMAL, VIEW)), 3.0);
	ALBEDO = vec3(0.10, 0.14, 0.14);
	ALPHA = mix(0.34, 0.85, rim);
	ROUGHNESS = 0.05;
	SPECULAR = 0.7;
}
