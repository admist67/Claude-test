shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Garden plants: colour comes with the vertices, the tops sway.
global uniform vec3 sun_glow : source_color;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float high = max(VERTEX.y, 0.0);
	VERTEX.x += sin(TIME * 1.5 + root.x * 0.8 + root.z * 0.6) * 0.03 * high * high;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.75;
	SPECULAR = 0.2;
	AO = 0.9;
	BACKLIGHT = sun_glow * ALBEDO * 0.9;
	NORMAL = normalize(mix(FRONT_FACING ? NORMAL : -NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, 0.35));
}
