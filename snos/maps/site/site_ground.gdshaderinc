// The building site: trodden clay with the ruts of lorries, a road of concrete slabs, crushed stone,
// weeds from the edges and what is left of the last rain. What lies where is painted by the map
// (see GroundPlan and TrackPlan).
uniform sampler2D dirt_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D dirt_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D slab_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D slab_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gravel_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gravel_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D turf_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D turf_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
// Repeats every 17 m: blots, depth, cracks, patches (see art/textures/make_yard.py).
uniform sampler2D marks_map : filter_linear_mipmap_anisotropic, repeat_enable;
// Gravel, turf, stains (under a half cement and sand, over it oil), water (0 is a roof, 1 a hollow).
uniform sampler2D plan_map : filter_linear, repeat_disable;
// Ruts: how deep, and which way the wheels went.
uniform sampler2D tracks_map : filter_linear, repeat_disable, hint_default_black;
uniform vec4 plan_area = vec4(0.0, 0.0, 1.0, 1.0);
// Corners of the places laid with slabs: x, z, x, z.
uniform vec4 slab_fields[4];
uniform vec3 turf_tint : source_color = vec3(1.0);
uniform vec3 dirt_tint : source_color = vec3(1.0);

#include "res://maps/mirror.gdshaderinc"

#ifdef LAMPS
// Where lamps shine down on it: x, y, z and how bright. Real lights would cost several times more
// here, where every pixel of the ground had to ask all of them.
uniform vec4 lamps[6];
uniform vec3 lamp_light = vec3(1.0, 0.44, 0.13);

vec3 lamps_at(vec3 at) {
	float sum = 0.0;
	for (int i = 0; i < 6; i++) {
		vec3 to = lamps[i].xyz - at;
		float far = dot(to, to);
		sum += lamps[i].w * to.y / ((1.0 + 0.28 * far) * sqrt(far));
	}
	return lamp_light * sum;
}
#endif

const vec2 SLAB = vec2(2.0, 3.0);
const vec3 CLAY = vec3(0.92, 0.84, 0.76);
const vec3 CEMENT = vec3(0.42, 0.40, 0.37);
const vec3 OIL = vec3(0.022, 0.020, 0.019);
const float LUGS = 0.19;  // metres between the marks of a tyre
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	vec2 p = world.xz;
	vec2 uv = p / 2.08;
	vec4 marks = texture(marks_map, p / 17.0);
	vec4 wide = texture(marks_map, p.yx / 59.0 + 0.31);
	vec2 on_plan = (p - plan_area.xy) / plan_area.zw;
	vec4 plan = texture(plan_map, on_plan);
	vec2 within = step(vec2(0.0), on_plan) * step(on_plan, vec2(1.0));
	vec3 track = texture(tracks_map, on_plan + (marks.rb - 0.5) * 0.0012).rgb * within.x * within.y;
	vec2 pixel = fwidth(p);
	float rough = marks.r - 0.5;

	// Slabs of two by three metres, every other row half a slab further.
	float slab = -100.0;
	for (int i = 0; i < 4; i++) {
		vec2 edge = min(p - slab_fields[i].xy, slab_fields[i].zw - p);
		slab = max(slab, min(edge.x, edge.y));
	}
	float row = floor((p.x + 1.0) / SLAB.x);
	vec2 inside = fract(vec2(p.x + 1.0, p.y + mod(row, 2.0) * 1.5) / SLAB);
	float lot = hash(vec2(row, floor((p.y + mod(row, 2.0) * 1.5) / SLAB.y)));
	vec2 joint = min(inside, 1.0 - inside) * SLAB;
	vec2 seam = (1.0 - smoothstep(vec2(0.012), vec2(0.03 + 0.05 * marks.r) + pixel, joint)) * min(vec2(1.0), 0.05 / pixel);
	float paved = smoothstep(-0.05, 0.06, slab - max(rough, 0.0) * 0.6);
	float gap = max(seam.x, seam.y);
	// Clay that the wheels carried onto the slabs lies in the joints, along the edges and in blots.
	float muddy = smoothstep(0.52, 0.74, wide.b * 0.12 + wide.r * 0.62 + rough * 0.7 + track.r * 0.24 + gap * 0.5);
	muddy = max(muddy, 1.0 - smoothstep(0.0, 0.9, slab + rough * 1.4));
	paved *= 1.0 - muddy * 0.88;

	float grown = smoothstep(0.45, 0.8, wide.r + rough * 0.5);
	float turf = plan.g + rough * 0.8 * (1.0 - abs(plan.g * 2.0 - 1.0)) - track.r * 0.55;
	turf = max(turf, gap * step(0.0, slab) * grown * 0.7);
	turf = smoothstep(0.42, 0.58, turf);
	float gravel = smoothstep(0.4, 0.6, plan.r + rough * 0.7) * (1.0 - paved);

	float level = marks.g * 0.42 + wide.g * 0.42 + (plan.a - 0.5) * 1.1;
	level += track.r * 0.13 * (1.0 - paved) + gap * 0.04 - turf * 0.10 - gravel * 0.12 - paved * 0.05;
	float open = smoothstep(0.02, 0.2, plan.a);
	float water = smoothstep(0.60, 0.612 + 0.7 * fwidth(level), level + rough * 0.02) * open;
	float damp = smoothstep(0.40, 0.60, level + rough * 0.2) * open;

	vec3 base = vec3(0.0);
	vec3 bumps = vec3(0.0);
	float hard = 1.0 - turf;
	if (turf < 0.99 && water < 0.99) {
		vec3 stone;
		vec3 relief;
		if (paved > 0.5) {
			stone = texture(slab_map, uv * 0.75 + lot).rgb;
			stone *= vec3(0.98, 0.96, 0.95) * mix(0.70, 1.04, lot) * mix(1.0, 0.35, gap);
			stone = mix(stone, texture(dirt_map, uv).rgb * CLAY * dirt_tint, muddy * 0.8 + 0.12);
			relief = texture(slab_normal, uv * 0.75 + lot).rgb;
			relief.xy += vec2(lot - 0.5, fract(lot * 7.0) - 0.5) * 0.05;
		} else if (gravel > 0.5) {
			stone = texture(gravel_map, uv).rgb * vec3(1.25, 1.20, 1.14);
			relief = texture(gravel_normal, uv).rgb;
		} else {
			vec2 far_uv = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p / 7.3;
			stone = mix(texture(dirt_map, uv).rgb, texture(dirt_map, far_uv).rgb, 0.45) * CLAY * dirt_tint;
			stone *= mix(0.78, 1.18, smoothstep(0.3, 0.75, wide.r));
			relief = texture(dirt_normal, uv).rgb;
			relief.xy = mix(relief.xy, texture(dirt_normal, far_uv).rg, 0.35);
			// The lugs of the tyres, as far as one can tell them apart.
			vec2 way = track.gb * 2.0 - 1.0;
			float along = dot(p, way) / LUGS;
			float lug = smoothstep(-0.3, 0.3, sin(TAU * along)) * smoothstep(0.35, 0.8, track.r);
			lug *= 1.0 - smoothstep(0.25, 0.5, max(pixel.x, pixel.y) / LUGS);
			stone *= mix(1.0, 0.66, smoothstep(0.1, 0.9, track.r)) * mix(1.0, 1.22, lug);
			relief.xy += way * cos(TAU * along) * lug * 0.10;
		}
		float pale = clamp((0.5 - plan.b) * 2.0 + rough * 0.5 * step(plan.b, 0.48), 0.0, 1.0);
		stone = mix(stone, CEMENT * (0.55 + stone.g * 1.7), pale * 0.75);
		float oil = smoothstep(0.5, 0.75, (plan.b - 0.5) * 2.0 + rough * 0.9);
		stone = mix(stone, OIL, oil * 0.75);
		damp = max(damp, oil * 0.6);
		base += stone * hard;
		bumps += relief * hard;
	}
	if (turf > 0.01) {
		vec3 grass = mix(texture(turf_map, uv).rgb, texture(turf_map, p.yx / 7.3).rgb, 0.45);
		base += grass * turf_tint * mix(vec3(0.70, 0.80, 0.70), vec3(1.35, 1.18, 0.90), smoothstep(0.3, 0.75, wide.r)) * turf;
		bumps += texture(turf_normal, uv).rgb * turf;
	}
	base *= mix(1.0, mix(0.56, 0.85, turf), damp);
	ALBEDO = mix(base, base * 0.6 + vec3(0.014, 0.010, 0.007), water);
	NORMAL_MAP = mix(bumps, vec3(0.5, 0.5, 1.0), max(water, damp * hard * 0.35));
	NORMAL_MAP_DEPTH = 1.1;
	ROUGHNESS = mix(mix(0.96, mix(0.55, 0.8, turf), damp), 0.06, water);
	SPECULAR = mix(mix(0.2, 0.36, damp * hard), 0.65, water);
	if (water > 0.0) {
		vec3 look = normalize(world - CAMERA_POSITION_WORLD);
		look.xz += rough * 0.015;
		look.y = max(-look.y, 0.002);
		RADIANCE = vec4(mirrored(vec3(p.x, 0.0, p.y), look), water);
	}
#ifdef LAMPS
	EMISSION = ALBEDO * lamps_at(world) * (1.0 - water * 0.7);
#endif
}
