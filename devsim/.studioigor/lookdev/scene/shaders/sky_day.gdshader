shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
uniform vec3 sky_top : source_color = vec3(0.36, 0.62, 0.98);
uniform vec3 sky_low : source_color = vec3(0.78, 0.90, 1.0);
uniform vec3 far_col : source_color = vec3(0.70, 0.80, 0.95);
uniform vec3 near_col : source_color = vec3(0.98, 0.80, 0.72);
uniform vec3 near_col2 : source_color = vec3(0.70, 0.88, 0.80);
uniform vec3 cloud_col : source_color = vec3(1.0);
uniform float horizon = 1.25;
uniform float energy = 1.0;
uniform float city = 1.0;
varying vec3 wp;
float h1(float n) { return fract(sin(n * 91.7) * 43758.5453); }
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p); f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}
void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec2 p = vec2(wp.x * 0.75 + wp.z * 0.2, wp.y);
	float t = clamp((p.y - horizon) / 2.2, 0.0, 1.0);
	vec3 col = mix(sky_low, sky_top, smoothstep(0.0, 1.0, t));
	// soft puffy clouds
	float c = 0.0;
	for (int i = 0; i < 3; i++) {
		vec2 cp = vec2(p.x * 0.9 + float(i) * 3.7, p.y * 2.2 - 3.5 - float(i) * 0.8);
		float blob = noise(cp * 1.3) * 0.6 + noise(cp * 2.7) * 0.3 + noise(cp * 5.0) * 0.1;
		float band = smoothstep(1.6, 0.2, abs(p.y - (1.9 + float(i) * 0.45)));
		c = max(c, smoothstep(0.52, 0.6, blob * band + 0.25 * band));
	}
	col = mix(col, cloud_col, c * 0.95);
	if (city > 0.5) {
		float bx = floor(p.x / 0.5 + 3.0);
		float hgt = horizon + 0.2 + h1(bx * 1.7) * 0.6;
		if (p.y < hgt) col = mix(far_col, sky_low, 0.35);
		float bx2 = floor(p.x / 0.75 + 11.0);
		float hgt2 = horizon - 0.2 + h1(bx2 * 2.3) * 0.55;
		if (p.y < hgt2) {
			col = mix(near_col, near_col2, step(0.5, h1(bx2 * 5.1)));
			vec2 cf = vec2(fract(p.x / 0.125), fract(p.y / 0.14));
			if (cf.x > 0.25 && cf.x < 0.75 && cf.y > 0.3 && cf.y < 0.75 && p.y < hgt2 - 0.08) col = mix(col, vec3(0.55, 0.72, 0.95), 0.6);
		}
	}
	ALBEDO = col * energy;
}
