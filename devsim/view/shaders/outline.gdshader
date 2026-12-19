shader_type spatial;
// Ink outline from depth only, one full-screen pass (works on Mobile and Compatibility).
// Darkens (blend_mul) the near side of every depth jump. Creases inside one silhouette are not drawn.
render_mode blend_mul, unshaded, fog_disabled, shadows_disabled, cull_disabled, depth_draw_never, depth_test_disabled;

uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform vec4 line_color : source_color = vec4(0.161, 0.129, 0.302, 1.0); // #29214d
uniform float thickness = 1.5; // px; view/outline_pass.gd scales it with the screen height
uniform float depth_thr = 0.05; // relative depth jump that counts as an edge
uniform float fade_far = 12.0; // m: lines fade out towards this distance

void vertex() {
	POSITION = vec4(VERTEX.xy, 1.0, 1.0);
}

float lin_depth(vec2 uv, mat4 ip) {
	float d = texture(depth_tex, uv).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec4 v = ip * vec4(uv * 2.0 - 1.0, d * 2.0 - 1.0, 1.0);
#else
	vec4 v = ip * vec4(uv * 2.0 - 1.0, d, 1.0);
#endif
	return -v.z / v.w;
}

void fragment() {
	vec2 px = thickness / vec2(textureSize(depth_tex, 0));
	mat4 ip = INV_PROJECTION_MATRIX;
	float d0 = lin_depth(SCREEN_UV, ip);
	float far = max(
			max(lin_depth(SCREEN_UV + vec2(px.x, 0.0), ip), lin_depth(SCREEN_UV - vec2(px.x, 0.0), ip)),
			max(lin_depth(SCREEN_UV + vec2(0.0, px.y), ip), lin_depth(SCREEN_UV - vec2(0.0, px.y), ip)));
	float edge = step(depth_thr, (far - d0) / d0);
	float k = edge * (1.0 - smoothstep(fade_far * 0.6, fade_far, d0));
	ALBEDO = mix(vec3(1.0), line_color.rgb, k);
}
