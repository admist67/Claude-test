shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;
uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
global uniform vec3 leaf_a : source_color;
global uniform vec3 leaf_b : source_color;
global uniform vec3 sun_glow : source_color;
varying float tone;

void vertex() {
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX += vec3(sin(TIME * 1.3 + world.x + world.z), 0.0, cos(TIME * 1.1 + world.z)) * 0.03 * UV.y;
	tone = COLOR.g;
}

void fragment() {
	vec4 leaf = texture(albedo_map, UV);
	float light = dot(leaf.rgb, vec3(0.35, 0.55, 0.1)) * 3.1;
	ALBEDO = mix(leaf_a, leaf_b, tone) * light * mix(0.55, 1.0, COLOR.r);
	ALPHA = leaf.a;
	ALPHA_SCISSOR_THRESHOLD = 0.45;
	ROUGHNESS = 0.75;
	SPECULAR = 0.2;
	AO = COLOR.r;
	AO_LIGHT_AFFECT = 0.5;
	BACKLIGHT = sun_glow * ALBEDO * 1.6;
	NORMAL = FRONT_FACING ? NORMAL : -NORMAL;
}
