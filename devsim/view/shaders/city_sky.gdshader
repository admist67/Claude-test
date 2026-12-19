shader_type spatial;
// Night sky on an inside-out sphere around the city: city glow at the horizon, stars,
// the moon (where the Moon light comes from), thin clouds and a passing plane.
render_mode unshaded, cull_front, depth_draw_never, fog_disabled;

uniform vec3 zenith : source_color = vec3(0.03, 0.035, 0.1);
uniform vec3 mid : source_color = vec3(0.09, 0.08, 0.22);
uniform vec3 horizon : source_color = vec3(0.42, 0.24, 0.36);
uniform vec3 moon_dir = vec3(-0.35, 0.55, -1.0);
uniform vec3 moon_color : source_color = vec3(1.0, 0.95, 0.85);
uniform float stars = 1.0;

varying vec3 dir;

float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1, 0)), f.x), mix(hash2(i + vec2(0, 1)), hash2(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	dir = VERTEX;
}

void fragment() {
	vec3 d = normalize(dir);
	float h = d.y;
	vec3 col = mix(horizon, mid, smoothstep(-0.02, 0.18, h));
	col = mix(col, zenith, smoothstep(0.18, 0.7, h));
	// stars: a grid on the sphere, one star per cell at most, gentle twinkle
	vec2 sp = vec2(atan(d.x, d.z), asin(clamp(h, -1.0, 1.0))) * 160.0;
	vec2 id = floor(sp);
	float r = hash2(id);
	if (r > 0.975) {
		vec2 c = vec2(hash2(id + 1.3), hash2(id + 7.1));
		float s = 1.0 - smoothstep(0.03, 0.16, length(fract(sp) - c));
		float tw = 0.65 + 0.35 * sin(TIME * (1.0 + r * 3.0) + r * 40.0);
		col += vec3(0.9, 0.92, 1.0) * s * tw * stars * smoothstep(0.06, 0.35, h) * (r - 0.975) * 40.0;
	}
	// thin clouds lit from below by the city
	float n = noise(vec2(d.x / max(h + 0.25, 0.05), d.z / max(h + 0.25, 0.05)) * 3.0 + vec2(TIME * 0.004, 0.0));
	float cl = smoothstep(0.55, 0.85, n) * smoothstep(0.02, 0.15, h) * (1.0 - smoothstep(0.3, 0.7, h));
	col = mix(col, vec3(0.3, 0.2, 0.34), cl * 0.55);
	// the moon with a soft halo
	vec3 md = normalize(moon_dir);
	float m = dot(d, md);
	col += moon_color * smoothstep(0.99955, 0.99975, m) * 1.6;
	col += vec3(0.55, 0.55, 0.8) * pow(max(m, 0.0), 220.0) * 0.35;
	// a plane crossing slowly with a blinking light
	float t = fract(TIME / 90.0);
	vec3 pd = normalize(vec3(mix(-1.2, 1.2, t), 0.32, -1.0));
	float p = smoothstep(0.99996, 0.99999, dot(d, pd));
	col += vec3(1.0, 0.3, 0.25) * p * step(0.5, fract(TIME * 1.1)) * 3.0;
	ALBEDO = col;
}
