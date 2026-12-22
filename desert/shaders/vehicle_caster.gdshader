shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
// Draws a vehicle for its own shadow map: only the distance along the sun.
#include "vehicle_bend.gdshaderinc"

global uniform mat4 vehicle_shadow;

varying float depth;

void vertex() {
	VERTEX = bend(VERTEX);
	depth = (vehicle_shadow * (MODEL_MATRIX * vec4(VERTEX, 1.0))).z;
}

void fragment() {
	ALBEDO = vec3(depth);
}
