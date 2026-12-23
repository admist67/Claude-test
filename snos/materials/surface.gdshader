shader_type spatial;
// Every solid in the village: tileable texture set, baked occlusion in vertex red, dirt near the ground.
uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm_map : filter_linear_mipmap_anisotropic, repeat_enable;
uniform vec3 tint : source_color = vec3(1.0);
uniform float saturation = 1.0;
uniform float uv_scale = 1.0;
uniform float bump = 1.0;
uniform float metal = 0.0;
uniform float splash = 0.45;
global uniform float wetness;
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 uv = UV * uv_scale;
	vec3 base = texture(albedo_map, uv).rgb;
	vec3 orm = texture(orm_map, uv).rgb;
	float patches = texture(orm_map, uv * 0.13 + 0.37).g;
	base = mix(vec3(dot(base, vec3(0.3, 0.6, 0.1))), base, saturation) * tint;
	base *= mix(0.86, 1.1, smoothstep(0.8, 1.0, patches));
	float mud = splash * exp(-max(world.y, 0.0) * 3.2);
	base = mix(base, vec3(0.13, 0.095, 0.062), mud * 0.8);
	ALBEDO = base * mix(1.0, 0.72, wetness);
	NORMAL_MAP = texture(normal_map, uv).rgb;
	NORMAL_MAP_DEPTH = bump;
	ROUGHNESS = mix(orm.g, orm.g * 0.55, wetness);
	METALLIC = metal * orm.b * 6.0;
	SPECULAR = 0.4;
	AO = orm.r * mix(0.38, 1.0, COLOR.r);
	AO_LIGHT_AFFECT = 0.35;
}
