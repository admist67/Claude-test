shader_type spatial;
// Fairy-light bulb: warm emissive that slowly twinkles, each bulb in its own phase.
render_mode unshaded, shadows_disabled, fog_disabled;
uniform vec3 color : source_color = vec3(1.0, 0.72, 0.38);
uniform float energy = 4.0;
uniform float twinkle = 0.3;

void fragment() {
	float ph = NODE_POSITION_WORLD.x * 9.0 + NODE_POSITION_WORLD.y * 5.0;
	ALBEDO = color * energy * (1.0 - twinkle + twinkle * sin(TIME * 1.8 + ph));
}
