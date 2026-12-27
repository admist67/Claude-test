// Every solid in the village: tileable texture set, baked occlusion in vertex red, dirt near the
// ground. HELD keeps a tool in front of the walls, POLISHED is for precious things that shine.
// With SHARDS defined the vertex reads which body it flies with (see ShardCanvas).
uniform sampler2D albedo_map : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D normal_map : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D orm_map : filter_linear_mipmap_anisotropic, repeat_enable;
#ifdef MANY
// One material for many looks, see MixedLook: the second UV of a corner says which line of the
// tables is its own. A line has what is a uniform else, in the same order.
uniform vec4 tints[MANY];
uniform vec4 ways[MANY];
uniform vec2 shines[MANY];
varying flat vec3 tint;
varying flat float saturation;
varying flat float uv_scale;
varying flat float bump;
varying flat float metal;
varying flat float splash;
varying flat float cast_metal;
varying flat float enamel;
#else
uniform vec3 tint : source_color = vec3(1.0);
uniform float saturation = 1.0;
uniform float uv_scale = 1.0;
uniform float bump = 1.0;
uniform float metal = 0.0;
uniform float splash = 0.45;
#endif
global uniform float wetness;
global uniform float fineness;  // 0 when the graphics chip lags: no small detail then
#ifdef HELD
#define POLISHED
instance uniform float in_front = 0.9;  // 0 for a blade that goes into the wall
#endif
#if defined(POLISHED) && !defined(MANY)
uniform float cast_metal = 0.0;  // 1 is smooth cast metal with only a trace of the texture
uniform float enamel = 0.0;  // 1 is a painted or plastic casing, smooth too
#endif
const float FINE = 4.7;
varying float height;
varying float soot;
#ifdef SHARDS
#include "res://materials/shard_vertex.gdshaderinc"
#endif

void vertex() {
	soot = 0.0;
	height = (MODEL_MATRIX * vec4(VERTEX, 1.0)).y;
#ifdef MANY
	int line = int(UV2.x + 0.5);
	tint = tints[line].rgb;
	saturation = tints[line].a;
	uv_scale = ways[line].x;
	bump = ways[line].y;
	metal = ways[line].z;
	splash = ways[line].w;
	cast_metal = shines[line].x;
	enamel = shines[line].y;
#endif
#ifdef SHARDS
	fly(VERTEX, NORMAL, TANGENT, CUSTOM0, soot);
	VERTEX += shiver(MODEL_MATRIX, VERTEX, CUSTOM0.x, TIME);
#endif
#ifdef HELD
	height = 9.0;
	POSITION = PROJECTION_MATRIX * MODELVIEW_MATRIX * vec4(VERTEX, 1.0);
	POSITION.z = mix(POSITION.z, POSITION.w, in_front);
#endif
}

void fragment() {
	vec2 uv = UV * uv_scale;
	vec3 base = texture(albedo_map, uv).rgb;
	vec3 orm = texture(orm_map, uv).rgb;
	float patches = texture(orm_map, uv * 0.13 + 0.37).g;
	vec3 bumps = texture(normal_map, uv).rgb;
#ifndef HELD
	// At arm's length the texture is stretched: its own small copy adds pores and fibres there.
	float near = (1.0 - smoothstep(1.2, 4.0, -VERTEX.z)) * fineness;
	vec2 across = dFdx(uv) * FINE;
	vec2 down = dFdy(uv) * FINE;
	if (near > 0.0) {
		vec2 fine = uv * FINE + 0.21;
		bumps.xy += (textureGrad(normal_map, fine, across, down).xy - 0.5) * near;
		float pores = textureGrad(orm_map, fine, across, down).r;
		base *= mix(1.0, 0.4 + 0.66 * pores, near);
	}
#endif
	base = mix(vec3(dot(base, vec3(0.3, 0.6, 0.1))), base, saturation) * tint;
	base *= mix(0.86, 1.1, smoothstep(0.8, 1.0, patches));
	float mud = splash * exp(-max(height, 0.0) * 3.2);
	base = mix(base, vec3(0.13, 0.095, 0.062), mud * 0.8);
	base = mix(base, vec3(0.018, 0.016, 0.014), soot * (0.65 + 0.35 * orm.r));
	ALBEDO = base * mix(1.0, 0.72, wetness);
	NORMAL_MAP = bumps;
	NORMAL_MAP_DEPTH = bump;
	ROUGHNESS = mix(orm.g, orm.g * 0.55, wetness);
	METALLIC = metal * orm.b * 6.0;
#ifdef POLISHED
	float even = max(cast_metal, enamel);
	ALBEDO = mix(ALBEDO, tint * (0.75 + 0.6 * patches * orm.g), even * 0.85);
	NORMAL_MAP_DEPTH = bump * (1.0 - 0.85 * even);
	ROUGHNESS = mix(ROUGHNESS, 0.3 + 0.25 * orm.g, even);
	METALLIC = max(METALLIC, 0.75 * cast_metal);
#ifndef HELD
	// Metal in a dark house mirrors hardly anything: here it always has a rim of bright sky.
	float seen = (INV_VIEW_MATRIX * vec4(reflect(-VIEW, NORMAL), 0.0)).y;
	float sky = mix(0.4, 0.85, smoothstep(-0.3, 0.05, seen)) + exp(-pow(seen * 5.0 - 1.1, 2.0));
	ALBEDO *= mix(1.0, sky, cast_metal);
#endif
	// Half precision again: smooth metal turned away from the eye must not divide by nothing.
	float facing = dot(NORMAL, VIEW);
	NORMAL = normalize(NORMAL + VIEW * max(0.12 - facing, 0.0));
	ROUGHNESS = mix(0.85, ROUGHNESS, smoothstep(0.05, 0.3, facing));
#endif
	SPECULAR = 0.4;
	AO = orm.r * mix(0.38, 1.0, COLOR.r);
	AO_LIGHT_AFFECT = 0.35;
}
