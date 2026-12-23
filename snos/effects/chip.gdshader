shader_type spatial;
render_mode cull_disabled;
varying flat vec4 particle;

void vertex() {
	particle = INSTANCE_CUSTOM;
	VERTEX *= particle.y * (1.0 - smoothstep(0.85, 1.0, particle.x));
}

void fragment() {
	ALBEDO = COLOR.rgb * (0.7 + 0.5 * particle.z);
	ROUGHNESS = mix(0.9, 0.08, clamp(1.0 - COLOR.a, 0.0, 1.0));
}
