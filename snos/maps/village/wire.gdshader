shader_type spatial;
render_mode cull_disabled, shadows_disabled;
// A wire is a ribbon that always faces the eye and never gets thinner than a pixel.

void vertex() {
	vec3 along = normalize(NORMAL);
	vec3 to_eye = CAMERA_POSITION_WORLD - VERTEX;
	float thick = max(0.011 + UV.y, length(to_eye) * 0.0009);  // UV.y: more than a wire
	VERTEX += normalize(cross(along, to_eye)) * thick * UV.x;
	NORMAL = vec3(0.0, 1.0, 0.0);
}

void fragment() {
	ALBEDO = vec3(0.03);
	ROUGHNESS = 0.6;
}
