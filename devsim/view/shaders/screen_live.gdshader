shader_type spatial;
// The monitor close up: the live IDE from a SubViewport, glowing a little (bloom threshold 0.9).
render_mode unshaded, fog_disabled, shadows_disabled;
uniform sampler2D tex : source_color, filter_linear;
uniform float energy = 1.08;

void fragment() {
	ALBEDO = texture(tex, UV).rgb * energy;
}
