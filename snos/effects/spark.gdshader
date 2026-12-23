shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
varying flat vec4 particle;

void vertex() {
	particle = INSTANCE_CUSTOM;
	VERTEX *= particle.y;
}

void fragment() {
	ALBEDO = mix(vec3(6.0, 3.6, 1.4), vec3(2.0, 0.4, 0.05), particle.x);
	ALPHA = 1.0 - particle.x;
}
