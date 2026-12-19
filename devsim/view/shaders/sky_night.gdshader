shader_type spatial;
render_mode unshaded, fog_disabled, shadows_disabled;
// world-space night city seen through the window
uniform vec3 sky_top : source_color = vec3(0.05, 0.06, 0.17);
uniform vec3 sky_mid : source_color = vec3(0.20, 0.14, 0.36);
uniform vec3 sky_low : source_color = vec3(0.95, 0.47, 0.36);
uniform vec3 far_col : source_color = vec3(0.17, 0.15, 0.33);
uniform vec3 near_col : source_color = vec3(0.07, 0.07, 0.16);
uniform vec3 win_warm : source_color = vec3(1.0, 0.72, 0.38);
uniform vec3 win_cold : source_color = vec3(0.45, 0.75, 1.0);
uniform float horizon = 1.25;
uniform float energy = 1.0;
uniform float stars_on = 1.0;
uniform float moon_on = 1.0;
uniform float sun_on = 0.0;
uniform float lit_far = 0.22;
uniform float lit_near = 0.2;
varying vec3 wp;

float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float h1(float n) { return fract(sin(n * 91.7) * 43758.5453); }

void vertex() { wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

vec3 layer(vec3 col, vec2 p, float w, float base, float range, vec3 bcol, float lit, float seed, float glow) {
	float bx = floor(p.x / w + seed);
	float hgt = base + h1(bx * 1.7 + seed) * range;
	float fx = fract(p.x / w + seed);
	if (h1(bx * 3.1 + seed) > 0.75) hgt += 0.35 * step(0.35, fx) * step(fx, 0.65); // tower
	if (p.y < hgt) {
		col = bcol;
		vec2 cell = vec2(floor(p.x / (w / 6.0)), floor(p.y / 0.13));
		vec2 cf = vec2(fract(p.x / (w / 6.0)), fract(p.y / 0.13));
		if (cf.x > 0.25 && cf.x < 0.75 && cf.y > 0.3 && cf.y < 0.75 && fx > 0.06 && fx < 0.94 && p.y < hgt - 0.08) {
			float r = h(cell + seed);
			if (r > 1.0 - lit) col = mix(win_warm, win_cold, step(0.55, h(cell * 1.3 + 7.0))) * glow;
		}
	}
	return col;
}

void fragment() {
	vec2 p = vec2(wp.x * 0.75 + wp.z * 0.2, wp.y);
	float t = clamp((p.y - horizon) / 2.2, 0.0, 1.0);
	vec3 col = mix(sky_low, sky_mid, smoothstep(0.0, 0.25, t));
	col = mix(col, sky_top, smoothstep(0.25, 1.0, t));
	// stars
	vec2 sc = floor(p * 18.0);
	if (h(sc) > 0.985 && t > 0.35) col += vec3(0.6) * h(sc * 2.0) * stars_on;
	// moon
	float md = length(p - vec2(-1.6, 2.35));
	col = mix(col, vec3(1.0, 0.96, 0.86) * 1.6, smoothstep(0.17, 0.15, md) * moon_on);
	col += vec3(0.25, 0.22, 0.35) * smoothstep(0.8, 0.0, md) * 0.35 * moon_on;
	float sd = length(p - vec2(-2.95, horizon + 0.95));
	col = mix(col, vec3(1.0, 0.86, 0.62) * 2.2, smoothstep(0.24, 0.22, sd) * sun_on);
	col += vec3(1.0, 0.55, 0.3) * smoothstep(1.6, 0.0, sd) * 0.45 * sun_on;
	col = layer(col, p, 0.55, horizon + 0.25, 0.9, far_col, lit_far, 3.0, 0.75);
	col = layer(col, p + vec2(0.3, 0.0), 0.8, horizon - 0.25, 0.85, near_col, lit_near, 11.0, 1.25);
	ALBEDO = col * energy;
}
