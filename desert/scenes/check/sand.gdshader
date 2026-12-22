shader_type spatial;
// Build-check sand: wind ripples from two sine fronts, no textures.

varying vec3 world_pos;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world_pos.xz;
	float bend = sin(p.x * 0.21) * 1.7 + sin(p.y * 0.13 + 1.0) * 2.3;
	float phase = p.y * 5.5 + bend + sin(p.x * 1.3) * 0.6;
	float fade = 1.0 - smoothstep(12.0, 45.0, length(VERTEX));
	float slope = cos(phase) * 0.22 * fade;
	vec3 n = normalize(vec3(0.0, 1.0, -slope));
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ALBEDO = mix(vec3(0.62, 0.36, 0.17), vec3(0.74, 0.47, 0.25), 0.5 + 0.5 * sin(phase) * fade);
	ROUGHNESS = 0.95;
	SPECULAR = 0.2;
}
