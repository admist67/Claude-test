shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec3 col_a : source_color = vec3(0.62, 0.42, 0.28);
uniform vec3 col_b : source_color = vec3(0.70, 0.49, 0.32);
uniform vec3 gap_col : source_color = vec3(0.35, 0.22, 0.15);
uniform float plank_w = 0.18;
uniform float plank_l = 1.2;
uniform float rough = 0.75;
uniform float spec = 0.3;
uniform float toon = 0.0;
varying vec3 wp;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float col_i = floor(wp.x / plank_w);
	float off = h(vec2(col_i, 3.0)) * plank_l;
	float row_i = floor((wp.z + off) / plank_l);
	float fx = fract(wp.x / plank_w);
	float fz = fract((wp.z + off) / plank_l);
	float r = h(vec2(col_i, row_i));
	vec3 c = mix(col_a, col_b, r);
	// subtle grain
	c *= 0.96 + 0.04 * sin(wp.z * 40.0 + r * 20.0);
	float gap = step(fx, 0.035) + step(1.0 - fz, 0.012);
	c = mix(c, gap_col, clamp(gap, 0.0, 1.0));
	ALBEDO = c;
	ROUGHNESS = rough;
	SPECULAR = spec;
}
