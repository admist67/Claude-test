shader_type spatial;
render_mode blend_mul, unshaded, fog_disabled, shadows_disabled, cull_disabled, depth_draw_never, depth_test_disabled;
uniform sampler2D depth_tex : hint_depth_texture, filter_nearest;
uniform sampler2D nr_tex : hint_normal_roughness_texture, filter_nearest;
uniform vec4 line_color : source_color = vec4(0.16, 0.13, 0.30, 1.0);
uniform float thickness = 1.5;
uniform float depth_thr = 0.05;
uniform float normal_thr = 0.6;
uniform float fade_far = 12.0;

void vertex() { POSITION = vec4(VERTEX.xy, 1.0, 1.0); }

float lin_depth(vec2 uv, mat4 ip) {
	float d = texture(depth_tex, uv).r;
	vec4 v = ip * vec4(uv * 2.0 - 1.0, d, 1.0);
	return -v.z / v.w;
}
vec3 nrm(vec2 uv) { return normalize(texture(nr_tex, uv).xyz * 2.0 - 1.0); }

void fragment() {
	vec2 px = thickness / vec2(textureSize(depth_tex, 0));
	vec2 uv = SCREEN_UV;
	float d0 = lin_depth(uv, INV_PROJECTION_MATRIX);
	vec3 n0 = nrm(uv);
	float edge = 0.0;
	vec2 offs[8] = vec2[](vec2(px.x, 0.0), vec2(-px.x, 0.0), vec2(0.0, px.y), vec2(0.0, -px.y),
		vec2(px.x, px.y) * 0.7, vec2(-px.x, px.y) * 0.7, vec2(px.x, -px.y) * 0.7, vec2(-px.x, -px.y) * 0.7);
	for (int i = 0; i < 8; i++) {
		float d = lin_depth(uv + offs[i], INV_PROJECTION_MATRIX);
		if ((d - d0) / d0 > depth_thr) edge = 1.0;
		vec3 n = nrm(uv + offs[i]);
		if (dot(n0, n) < normal_thr) edge = max(edge, 0.8);
	}
	float k = edge * (1.0 - smoothstep(fade_far * 0.6, fade_far, d0));
	ALBEDO = mix(vec3(1.0), line_color.rgb, k);
}
