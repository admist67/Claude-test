shader_type spatial;
// The yard of the brickworks after the rain: old asphalt, a road of concrete slabs, ballast by the
// rails and turf that breaks through. What lies where is painted by the map (see GroundPlan).
// It fills half the screen: five or six pictures are read for a pixel, more only on the seams.
uniform sampler2D asphalt_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;  // alpha: height
uniform sampler2D asphalt_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D slab_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D slab_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gravel_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D gravel_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D turf_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D turf_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
// Repeats every 17 m: blots, depth, cracks, patches (see art/textures/make_yard.py).
uniform sampler2D marks_map : filter_linear_mipmap_anisotropic, repeat_enable;
// Gravel, turf, stains (under a half clay, over it oil), water (0 is a roof, 1 a hollow).
uniform sampler2D plan_map : filter_linear, repeat_disable;
uniform vec4 plan_area = vec4(0.0, 0.0, 1.0, 1.0);
// Corners of the places laid with slabs: x, z, x, z.
uniform vec4 slab_fields[3];
uniform vec3 turf_tint : source_color = vec3(1.0);
uniform vec3 dirt_tint : source_color = vec3(1.0);
global uniform float wetness;

// What stands in the water upside down: the sky as in sky.gdshader and the biggest buildings.
uniform sampler2D clouds : filter_linear, repeat_disable;
uniform vec3 zenith : source_color;
uniform vec3 middle : source_color;
uniform vec3 horizon : source_color;
uniform vec3 glow : source_color;
uniform vec3 cloud_light : source_color;
uniform vec3 cloud_dark : source_color;
uniform vec3 to_sun = vec3(0.0, 1.0, 0.0);
uniform vec3 sun_light : source_color = vec3(1.0);
const int SOLIDS = 11;
uniform vec3 solid_low[SOLIDS];
uniform vec3 solid_high[SOLIDS];
uniform vec4 solid_color[SOLIDS] : source_color;  // alpha: how much of the wall is windows

const vec2 SLAB = vec2(2.0, 6.0);
const vec3 CLAY = vec3(0.26, 0.165, 0.095);
const vec3 OIL = vec3(0.018, 0.017, 0.018);
varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

vec3 sky_color(vec3 way) {
	vec3 color = mix(horizon, middle, smoothstep(0.0, 0.28, way.y));
	color = mix(color, zenith, smoothstep(0.2, 0.85, way.y));
	float toward = max(dot(way, to_sun), 0.0);
	color += glow * (pow(toward, 9.0) * 0.55 + pow(toward, 81.0) * 0.8);
	vec2 cloud = textureLod(clouds, way.xz / (1.0 + way.y) * 0.5 + 0.5, 0.0).rg;
	float mask = cloud.r * smoothstep(0.015, 0.16, way.y);
	vec3 white = mix(cloud_dark, cloud_light, cloud.g) + glow * pow(toward, 5.0) * 0.5 * (1.1 - mask);
	color = mix(color, white, mask * 0.9);
	return color + sun_light * smoothstep(0.9993, 0.9997, toward) * 4.0;
}

vec3 mirrored(vec3 from, vec3 way) {
	vec3 back = 1.0 / (way + vec3(1e-5));
	float nearest = 1000.0;
	vec3 seen = vec3(0.0);
	for (int i = 0; i < SOLIDS; i++) {
		vec3 a = (solid_low[i] - from) * back;
		vec3 b = (solid_high[i] - from) * back;
		vec3 enter = min(a, b);
		vec3 leave = max(a, b);
		float at = max(enter.x, enter.z);
		if (at > 0.0 && at < nearest && at < min(leave.y, min(leave.x, leave.z))) {
			nearest = at;
			bool side = enter.x > enter.z;
			float lit = side ? -sign(way.x) * to_sun.x : -sign(way.z) * to_sun.z;
			vec3 spot = from + way * at;
			float pane = step(0.5, fract((side ? spot.z : spot.x) / 3.6)) * step(0.35, fract(spot.y / 3.4));
			seen = solid_color[i].rgb * (mix(middle, horizon, 0.6) * 1.8 + sun_light * max(lit, 0.0) * 1.1);
			seen *= 1.0 - 0.75 * pane * solid_color[i].a;
		}
	}
	if (nearest < 1000.0) {
		return mix(horizon, seen, exp(-nearest * 0.006));
	}
	return sky_color(way);
}

void fragment() {
	vec2 p = world.xz;
	vec2 uv = p / 2.5;
	vec4 marks = texture(marks_map, p / 17.0);
	vec4 wide = texture(marks_map, p.yx / 59.0 + 0.31);
	vec4 plan = texture(plan_map, (p - plan_area.xy) / plan_area.zw);
	vec2 pixel = fwidth(p);
	float rough = marks.r - 0.5;

	// Slabs of two by six metres, every other row half a slab further.
	float slab = -100.0;
	for (int i = 0; i < 3; i++) {
		vec2 edge = min(p - slab_fields[i].xy, slab_fields[i].zw - p);
		slab = max(slab, min(edge.x, edge.y));
	}
	float row = floor((p.x + 1.0) / SLAB.x);
	vec2 inside = fract(vec2(p.x + 1.0, p.y + mod(row, 2.0) * 3.0) / SLAB);
	vec2 number = vec2(row, floor((p.y + mod(row, 2.0) * 3.0) / SLAB.y));
	float lot = hash(number);
	vec2 joint = min(inside, 1.0 - inside) * SLAB;
	vec2 seam = (1.0 - smoothstep(vec2(0.008), vec2(0.022 + 0.03 * marks.r) + pixel, joint)) * min(vec2(1.0), 0.03 / pixel);
	float paved = smoothstep(-0.02, 0.05, slab - max(rough, 0.0) * 0.5);
	float gap = max(seam.x, seam.y) * paved;

	// Turf comes from the edges, along the joints and out of the wider cracks.
	float grown = smoothstep(0.45, 0.8, wide.r + rough * 0.5);
	float sprout = paved * grown * (1.0 - smoothstep(0.0, 0.05 + 0.13 * marks.r, min(joint.x, joint.y)));
	sprout = max(sprout, (1.0 - paved) * smoothstep(0.55, 0.8, marks.b) * smoothstep(0.55, 0.8, wide.r));
	float turf = smoothstep(0.42, 0.56, max(plan.g + rough * 0.8 * (1.0 - abs(plan.g * 2.0 - 1.0)), sprout * 0.8));
	float gravel = smoothstep(0.4, 0.6, plan.r + rough * 0.7) * (1.0 - paved);

	// Water: 0 is a dry place under a roof, over 1 it stands.
	float level = marks.g * 0.42 + wide.g * 0.42 + (plan.a - 0.5) * 1.1;
	level += paved * (dot(inside - 0.5, vec2(lot - 0.5, fract(lot * 7.0) - 0.5)) * 0.28 + gap * 0.05);
	level -= turf * 0.10 + gravel * 0.12;
	float open = smoothstep(0.02, 0.2, plan.a) * wetness;
	float water = smoothstep(0.60, 0.612 + 0.7 * fwidth(level), level + rough * 0.02) * open;
	float damp = smoothstep(0.30, 0.56, level + rough * 0.25) * open;

	vec3 base = vec3(0.0);
	vec3 bumps = vec3(0.0);
	float height = 0.5;
	float hard = 1.0 - turf;
	if (turf < 0.99 && water < 0.99) {
		vec4 stone;
		vec3 relief;
		if (paved > 0.5) {
			stone = texture(slab_map, uv * 0.9 + lot);
			stone.rgb *= vec3(0.88, 0.93, 1.0) * mix(0.72, 1.02, lot) * mix(vec3(1.0), vec3(0.24, 0.21, 0.18), gap);
			relief = texture(slab_normal, uv * 0.9 + lot).rgb;
			relief.xy += vec2(lot - 0.5, fract(lot * 7.0) - 0.5) * 0.045;
		} else if (gravel > 0.5) {
			stone = texture(gravel_map, p / 2.08) * 1.3;
			relief = texture(gravel_normal, p / 2.08).rgb;
		} else {
			stone = texture(asphalt_map, uv);
			stone.rgb *= vec3(0.93, 0.98, 1.08);  // the low sun makes it brown enough
			relief = texture(asphalt_normal, uv).rgb;
			float patched = smoothstep(0.48, 0.52, marks.a);
			float tar = (1.0 - smoothstep(0.05, 0.16, abs(marks.a - 0.5))) * step(0.02, marks.a);
			float crack = smoothstep(0.80, 0.90, marks.b) * (1.0 - patched);
			stone.rgb *= mix(1.0, 0.62, patched) * mix(1.0, 0.35, tar) * mix(0.8, 1.15, smoothstep(0.3, 0.7, wide.r));
			stone.rgb *= 1.0 - 0.8 * crack;
			height = stone.a;
		}
		float clay = clamp((0.5 - plan.b) * 2.0 + rough * 0.5 * step(plan.b, 0.48), 0.0, 1.0);
		stone.rgb = mix(stone.rgb, CLAY * dirt_tint * (0.6 + stone.g * 1.6), clay * 0.85);
		float oil = smoothstep(0.5, 0.75, (plan.b - 0.5) * 2.0 + rough * 0.9);
		stone.rgb = mix(stone.rgb, OIL, oil * 0.75);
		damp = max(damp, oil * 0.8);
		base += stone.rgb * hard;
		bumps += relief * hard;
	}
	if (turf > 0.01) {
		vec3 grass = mix(texture(turf_map, p / 2.08).rgb, texture(turf_map, p.yx / 7.3).rgb, 0.45);
		base += grass * turf_tint * mix(vec3(0.62, 0.74, 0.66), vec3(1.40, 1.22, 0.92), smoothstep(0.3, 0.75, wide.r)) * turf;
		bumps += texture(turf_normal, p / 2.08).rgb * turf;
	}
	// Wet stone is dark, and shines where the water fills its pores.
	base *= mix(1.0, mix(0.5, 0.85, turf), damp);
	ALBEDO = mix(base, base * 0.6 + vec3(0.012, 0.010, 0.008), water);
	NORMAL_MAP = mix(bumps, vec3(0.5, 0.5, 1.0), max(water, damp * hard * (1.0 - height) * 0.7));
	NORMAL_MAP_DEPTH = 1.0;
	ROUGHNESS = mix(mix(0.95, mix(0.42, 0.75, turf), damp), 0.06, water);
	SPECULAR = mix(mix(0.2, 0.4, damp * hard), 0.65, water);
	if (water > 0.0) {
		vec3 look = normalize(world - CAMERA_POSITION_WORLD);
		look.xz += rough * 0.015;
		look.y = max(-look.y, 0.002);
		RADIANCE = vec4(mirrored(vec3(p.x, 0.0, p.y), look), water);
	}
}
