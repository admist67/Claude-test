shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;
// Dust puff: a soft card lit by hand from its own normal map. COLOR.r spin, COLOR.a opacity,
// INSTANCE_CUSTOM.x height of the ground it must not cut into.
#include "haze.gdshaderinc"

uniform vec4 lit_color : source_color;
uniform vec4 shade_color : source_color;
uniform sampler2D puff_map : filter_linear_mipmap, repeat_disable;

varying vec3 world_pos;
varying vec4 tint;
varying float floor_y;

void vertex() {
	vec3 center = MODEL_MATRIX[3].xyz;
	float size = length(MODEL_MATRIX[0].xyz);
	float spin = COLOR.r * 6.283;
	vec2 p = VERTEX.xy * size;
	p = vec2(cos(spin) * p.x - sin(spin) * p.y, sin(spin) * p.x + cos(spin) * p.y);
	world_pos = center + INV_VIEW_MATRIX[0].xyz * p.x + INV_VIEW_MATRIX[1].xyz * p.y;
	tint = vec4(cos(spin), sin(spin), 0.0, COLOR.a);
	floor_y = INSTANCE_CUSTOM.x;
	MODELVIEW_MATRIX = VIEW_MATRIX;
	VERTEX = world_pos;
}

void fragment() {
	vec4 t = texture(puff_map, UV);
	vec3 n = vec3((t.xy - 0.5) * 2.0, 1.1);
	n.xy = vec2(tint.x * n.x - tint.y * n.y, tint.y * n.x + tint.x * n.y);
	n = normalize(n);
	vec3 sun_view = normalize((VIEW_MATRIX * vec4(sun_direction, 0.0)).xyz);
	float wrap = clamp(dot(n, sun_view) * 0.5 + 0.55, 0.0, 1.0);
	float back = pow(max(dot(normalize(world_pos - CAMERA_POSITION_WORLD), sun_direction), 0.0), 3.0);
	vec3 col = mix(shade_color.rgb, lit_color.rgb, wrap * wrap);
	col += lit_color.rgb * back * (1.0 - t.a * 0.6) * 0.8;
	float ground = smoothstep(0.0, 0.55, world_pos.y - floor_y);
	vec4 air = haze(world_pos, CAMERA_POSITION_WORLD);
	ALBEDO = mix(col, air.rgb, air.a);
	float near = smoothstep(0.8, 3.5, length(world_pos - CAMERA_POSITION_WORLD));
	ALPHA = t.a * tint.a * ground * near;
}
