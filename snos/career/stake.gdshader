shader_type spatial;
render_mode cull_disabled, specular_disabled;
// Colours come with the vertices. UV.x is how far a point of the flag is from the pole.
global uniform vec3 sun_glow : source_color;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float t = TIME * 4.6 + root.x * 1.7 + root.z * 1.1;
	float free = UV.x * UV.x;
	VERTEX.z += (sin(t - UV.x * 5.2) * 0.055 + sin(t * 1.63 - UV.x * 9.0) * 0.022) * free;
	VERTEX.y += sin(t * 0.71) * 0.028 * free;
	VERTEX.x -= 0.05 * free;
}

void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.8;
	BACKLIGHT = sun_glow * ALBEDO * (UV.x > 0.0 ? 0.9 : 0.0);
	NORMAL = normalize(FRONT_FACING ? NORMAL : -NORMAL);
}
