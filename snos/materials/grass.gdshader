shader_type spatial;
render_mode cull_disabled;
global uniform vec3 grass_low : source_color;
global uniform vec3 grass_high : source_color;
global uniform vec3 sun_glow : source_color;
varying float tone;

void vertex() {
	vec3 root = MODEL_MATRIX[3].xyz;
	float sway = sin(TIME * 1.7 + root.x * 0.8 + root.z * 0.6) * 0.06 + 0.02;
	VERTEX.x += sway * COLOR.r * COLOR.r;
	tone = COLOR.g * 0.6 + 0.4 * fract(sin(dot(root.xz, vec2(12.9, 78.2))) * 437.5);
}

void fragment() {
	ALBEDO = mix(grass_low, grass_high, clamp(COLOR.r * 0.75 + tone * 0.45, 0.0, 1.0)) * mix(0.35, 1.05, COLOR.r) * (0.75 + 0.5 * tone);
	ROUGHNESS = 0.8;
	SPECULAR = 0.15;
	AO = mix(0.35, 1.0, COLOR.r);
	AO_LIGHT_AFFECT = 0.6;
	BACKLIGHT = sun_glow * ALBEDO * COLOR.r * 1.4;
	NORMAL = normalize(mix(NORMAL, (VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz, 0.6));
}
