shader_type spatial;
// Outline from depth only (works in Mobile and Compatibility): normals are rebuilt from depth.
render_mode blend_mul, unshaded, fog_disabled, shadows_disabled, cull_disabled, depth_draw_never, depth_test_disabled;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform vec4 line_color : source_color = vec4(0.16, 0.13, 0.30, 1.0);
uniform float thickness = 1.5;
uniform float depth_thr = 0.05;
uniform float normal_thr = -1.0;
uniform float fade_far = 12.0;

void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }

vec3 vpos(vec2 uv, mat4 ip) {
	float d = texture(depth_tex, uv).r;
#if CURRENT_RENDERER == RENDERER_COMPATIBILITY
	vec4 v = ip * vec4(uv * 2.0 - 1.0, d * 2.0 - 1.0, 1.0);
#else
	vec4 v = ip * vec4(uv * 2.0 - 1.0, d, 1.0);
#endif
	return v.xyz / v.w;
}
vec3 nrm_at(vec2 uv, vec2 px, mat4 ip) {
	vec3 c = vpos(uv, ip);
	vec3 r = vpos(uv + vec2(px.x, 0.0), ip);
	vec3 u = vpos(uv + vec2(0.0, px.y), ip);
	return normalize(cross(r - c, u - c));
}

void fragment() {
	vec2 px = thickness / vec2(textureSize(depth_tex, 0));
	vec2 uv = SCREEN_UV;
	vec3 p0 = vpos(uv, INV_PROJECTION_MATRIX);
	float d0 = -p0.z;
	vec3 n0 = nrm_at(uv, px * 0.5, INV_PROJECTION_MATRIX);
	float edge = 0.0;
	vec2 offs[4] = vec2[](vec2(px.x, 0.0), vec2(-px.x, 0.0), vec2(0.0, px.y), vec2(0.0, -px.y));
	for (int i = 0; i < 4; i++) {
		float d = -vpos(uv + offs[i], INV_PROJECTION_MATRIX).z;
		if ((d - d0) / d0 > depth_thr) edge = 1.0;
		vec3 n = nrm_at(uv + offs[i], px * 0.5, INV_PROJECTION_MATRIX);
		if (abs(dot(n0, n)) < normal_thr) edge = max(edge, 0.8);
	}
	float k = edge * (1.0 - smoothstep(fade_far * 0.6, fade_far, d0));
	ALBEDO = mix(vec3(1.0), line_color.rgb, k);
}
