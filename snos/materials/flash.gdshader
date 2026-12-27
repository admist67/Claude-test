shader_type spatial;
render_mode unshaded;
// The red glass of a warning light: it glows up and goes out again, every two seconds.
uniform vec3 dark : source_color = vec3(0.34, 0.03, 0.02);
uniform vec3 bright : source_color = vec3(1.0, 0.16, 0.08);
const float PACE = 3.1;

void fragment() {
	float lit = smoothstep(0.35, 0.95, sin(TIME * PACE));
	float edge = 0.65 + 0.35 * dot(normalize(NORMAL), normalize(VIEW));
	ALBEDO = mix(dark, bright * 2.2, lit) * edge;
}
