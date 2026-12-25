shader_type spatial;
// A line of powder on the ground, one short piece per instance. INSTANCE_CUSTOM: x 1 once burnt, y how
// hot it still is.
render_mode blend_mix, depth_draw_never, cull_disabled, specular_disabled;

// Any stony texture: near it gives the grains, stretched wide the uneven sides of the heap.
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;

varying vec2 at;
varying flat vec2 fire;

float lump(vec2 place) {
	return clamp((texture(grain, place).r - 0.36) * 3.2, -0.5, 0.5);
}

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	at = world.xz + world.y * 0.7;
	fire = INSTANCE_CUSTOM.xy;
}

void fragment() {
	float wide = lump(at * 0.16);
	float fine = lump(at.yx * 1.1);
	float side = abs(UV.y * 2.0 - 1.0);
	// Whole: a thin heap, single grains beside it. Burnt: a wider dark stain that fades out.
	float heap = smoothstep(0.62, 0.40, side + wide * 0.55 + fine * 0.45);
	float stain = smoothstep(1.0, 0.1, side + wide * 0.7) * (0.62 + fine * 0.4);
	float light = clamp(0.45 + fine * 1.1 - side * 0.25, 0.0, 1.0);
	vec3 powder = mix(vec3(0.010, 0.010, 0.012), vec3(0.115, 0.110, 0.105), light * light);
	vec3 ash = mix(vec3(0.018, 0.015, 0.013), vec3(0.16, 0.15, 0.14), smoothstep(0.22, 0.45, fine));
	ALBEDO = mix(powder, ash, fire.x);
	ALPHA = mix(heap, stain, fire.x);
	ROUGHNESS = 0.95;
	float ember = fire.y * fire.y * fire.y;
	EMISSION = vec3(2.0, 0.42, 0.05) * ember * smoothstep(0.8, 0.15, side) * (0.55 + fine);
}
