shader_type spatial;
// The notch of an axe in a trunk, drawn on a piece of a cylinder: two slopes of fresh wood that meet
// in a dark line. UV.x runs round the trunk, UV.y down it.
uniform vec3 wood : source_color = vec3(0.80, 0.60, 0.36);

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float rough = 0.05 * sin(UV.x * 41.0) + 0.04 * sin(UV.x * 97.0 + 1.3);
	float open = sqrt(max(1.0 - at.x * at.x, 0.0)) * (0.92 + rough);
	if (abs(at.y) > open) {
		discard;
	}
	float deep = 1.0 - abs(at.y) / max(open, 0.001);
	float fibre = 0.86 + 0.14 * sin(UV.x * 160.0 + sin(UV.y * 9.0) * 3.0);
	ALBEDO = wood * fibre * mix(1.0, 0.22, pow(deep, 3.0)) * (at.y < 0.0 ? 0.6 : 1.0);
	ROUGHNESS = 0.9;
	SPECULAR = 0.1;
}
