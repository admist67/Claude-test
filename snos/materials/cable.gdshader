shader_type spatial;
// A cable from 0 to -1 along Z: hangs in the middle, or trembles like a string.
render_mode cull_back;
instance uniform float sag = 0.0;
instance uniform float hum = 0.0;
varying float along;

void vertex() {
	VERTEX.z -= 0.5;  // the mesh has its middle at 0
	along = -VERTEX.z;
	float belly = 4.0 * along * (1.0 - along);
	VERTEX.y -= sag * belly;
	VERTEX.y += hum * sin(along * 9.42) * sin(TIME * 90.0);
	VERTEX.x += hum * sin(along * 6.28) * sin(TIME * 71.0);
}

void fragment() {
	float length_seen = length((MODEL_MATRIX * vec4(0.0, 0.0, 1.0, 0.0)).xyz);
	// Twisted strands.
	float strand = 0.5 + 0.5 * sin(along * length_seen * 190.0 + UV.x * 18.85);
	ALBEDO = vec3(0.36, 0.36, 0.37) * (0.45 + 0.75 * strand);
	METALLIC = 0.7;
	ROUGHNESS = 0.42;
}
