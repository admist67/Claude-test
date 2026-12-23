shader_type spatial;
// Turf, bare dirt and a two-rut road that bends through the village.
uniform sampler2D turf_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D turf_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
// Only for wide blots and for what lies under: no need to see them sharp at a slant.
uniform sampler2D dirt_orm : filter_linear_mipmap, repeat_enable;
uniform sampler2D dirt_soft : source_color, filter_linear_mipmap, repeat_enable;
uniform vec3 turf_tint : source_color = vec3(1.0);
uniform vec3 dirt_tint : source_color = vec3(1.0);
uniform vec3 litter_tint : source_color = vec3(0.6, 0.3, 0.05);
uniform float litter = 0.0;
// Painted by the map: red is trodden earth, green is a dug garden. yard_area: corner and size.
uniform sampler2D yard_map : filter_linear, repeat_disable, hint_default_black;
uniform vec4 yard_area = vec4(0.0, 0.0, 1.0, 1.0);
global uniform float wetness;
varying vec3 world;

float road_axis(float z) {
	return -0.35 + 0.9 * sin(z * 0.055 + 0.4) - 0.36;
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world.xz;
	vec2 uv = p / 2.08;
	vec2 far_uv = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p / 7.3;
	float blot = texture(dirt_orm, p / 23.0).r * 0.5 + texture(dirt_soft, p / 31.0).g * 1.6;
	float fine = texture(dirt_soft, uv * 0.7).g;
	float off = abs(p.x - road_axis(p.y) + (fine - 0.18) * 0.7);
	float rut = 1.0 - smoothstep(0.18, 0.42, abs(off - 0.82));
	float road = 1.0 - smoothstep(1.25, 1.9, off);
	float bare = max(road * 0.78, rut);
	bare = max(bare, smoothstep(0.98, 1.22, blot) * 0.75);
	vec2 yard_uv = (p - yard_area.xy) / yard_area.zw;
	vec2 inside = step(vec2(0.0), yard_uv) * step(yard_uv, vec2(1.0));
	vec2 yard = texture(yard_map, yard_uv).rg * inside.x * inside.y;
	bare = max(bare, max(yard.r * 0.9, yard.g));
	bare = clamp(smoothstep(0.35, 0.65, bare + (fine - 0.17) * 1.6), 0.0, 1.0);
	// The ground fills half the screen, so it reads only what shows: turf, earth, or both between.
	// At the edge of a branch the mip level may be wrong, but there it weighs only a hundredth.
	vec3 base = vec3(0.0);
	vec3 bumps = vec3(0.0);
	if (bare < 0.99) {
		vec3 turf = mix(texture(turf_map, uv).rgb, texture(turf_map, far_uv).rgb, 0.45) * turf_tint;
		turf *= mix(0.75, 1.2, smoothstep(0.75, 1.15, blot));
		if (litter > 0.01) {
			float leaf = smoothstep(0.62, 0.70, texture(turf_map, uv * 0.61).g * 1.6 + litter - 0.35);
			turf = mix(turf, litter_tint * (0.5 + texture(turf_map, uv * 1.7).g * 1.8), leaf * 0.75);
		}
		base += turf * (1.0 - bare);
		bumps += texture(turf_normal, uv).rgb * (1.0 - bare);
	} else {
		bare = 1.0;
	}
	if (bare > 0.01) {
		vec3 dirt = mix(texture(dirt_map, uv).rgb, texture(dirt_soft, far_uv).rgb, 0.4) * dirt_tint;
		dirt *= mix(vec3(1.0), vec3(0.50, 0.42, 0.37), smoothstep(0.3, 0.8, yard.g + (fine - 0.17)));
		base += dirt * bare;
		bumps += texture(dirt_normal, uv).rgb * bare;
	}
	base *= mix(1.0, 0.72, rut);
	float puddle = 0.0;
	if (wetness >= 0.6) {
		puddle = wetness * smoothstep(0.25, 0.6, rut + road * 0.35 - 0.2) * smoothstep(0.80, 0.90, texture(dirt_soft, p / 9.0).g * 3.4 + 0.26);
	}
	ALBEDO = mix(base * mix(1.0, 0.62, wetness), vec3(0.035, 0.03, 0.025), puddle);
	NORMAL_MAP = mix(bumps, vec3(0.5, 0.5, 1.0), puddle);
	NORMAL_MAP_DEPTH = 1.1;
	ROUGHNESS = mix(mix(0.96, 0.62, wetness * bare), 0.04, puddle);
	SPECULAR = mix(0.25, 0.6, puddle);
	AO = mix(0.8, 1.0, bare);
}
