shader_type spatial;
// The shine round a small lamp: faces the eye and stands in front of what the lamp sits in.
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled, skip_vertex_transform;

const float FORWARD = 0.3;

void vertex() {
	vec3 middle = (VIEW_MATRIX * vec4(MODEL_MATRIX[3].xyz, 1.0)).xyz;
	VERTEX = middle - normalize(middle) * FORWARD + VERTEX;
	NORMAL = vec3(0.0, 0.0, 1.0);
}

void fragment() {
	float near = max(1.0 - 2.0 * length(UV - 0.5), 0.0);
	ALBEDO = vec3(1.0, 0.1, 0.04) + vec3(0.6, 0.5, 0.35) * pow(near, 6.0);
	ALPHA = near * near;
}
