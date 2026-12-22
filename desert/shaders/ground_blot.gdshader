shader_type spatial;
render_mode unshaded, depth_draw_never, cull_disabled, shadows_disabled;
// The long shadow of a stone or a bush: takes the sun away from the sand under it.
#include "haze.gdshaderinc"
#include "baked_sun.gdshaderinc"

uniform vec4 shade_color : source_color = vec4(0.10, 0.06, 0.09, 1.0);
uniform float depth_of_shade = 0.62;
uniform sampler2D noise_map : repeat_enable, filter_linear_mipmap;
uniform float reach = 110.0;

varying vec3 world_pos;
varying float strength;
varying vec2 seed;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	strength = baked_sun(world_pos.xz) * INSTANCE_CUSTOM.x;
	seed = MODEL_MATRIX[3].xz;
	vec3 to_eye = CAMERA_POSITION_WORLD - world_pos;
	float away = length(to_eye);
	strength *= 1.0 - smoothstep(reach * 0.6, reach, away);
	world_pos += to_eye / away * min(0.05 + away * 0.006, away * 0.3);
}

void fragment() {
	float x = abs(UV.x * 2.0 - 1.0);
	float y = UV.y;
	float ragged = (texture(noise_map, seed + UV * vec2(0.09, 0.16)).b - 0.5) * 0.5;
	float width = sqrt(max(1.0 - pow(abs(y * 2.0 - 1.0), 2.6), 0.0)) * 0.86 + ragged;
	float soft = mix(0.10, 0.42, y);
	float inside = 1.0 - smoothstep(width - soft, width + soft * 0.4, x);
	float a = inside * strength * (1.0 - y * 0.45) * (1.0 - haze(world_pos, CAMERA_POSITION_WORLD).a);
	a *= smoothstep(0.0, 0.05, y) * (1.0 - smoothstep(0.8, 1.0, y));
	ALBEDO = shade_color.rgb;
	ALPHA = a * depth_of_shade;
}
