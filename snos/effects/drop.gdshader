shader_type spatial;
render_mode unshaded, blend_mix, cull_disabled, depth_draw_never, shadows_disabled;
// Drops of water that fly so fast that they look like threads.
varying flat vec4 particle;

void vertex() {
	particle = INSTANCE_CUSTOM;
	VERTEX *= particle.y;
}

void fragment() {
	ALBEDO = vec3(0.62, 0.68, 0.74);
	ALPHA = 0.55 * (1.0 - particle.x);
}
