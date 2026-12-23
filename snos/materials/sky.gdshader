shader_type sky;
uniform vec3 zenith : source_color;
uniform vec3 middle : source_color;
uniform vec3 horizon : source_color;
uniform vec3 glow : source_color;
uniform vec3 cloud_light : source_color;
uniform vec3 cloud_dark : source_color;
uniform float cover = 0.45;
uniform float cloud_scale = 1.0;
uniform float sun_size = 0.022;
uniform float glow_power = 9.0;
uniform float forest = 1.0;
uniform vec3 forest_color : source_color;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float value(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	float sum = 0.0;
	float amp = 0.5;
	for (int i = 0; i < 6; i++) {
		sum += value(p) * amp;
		p = mat2(vec2(1.6, 1.2), vec2(-1.2, 1.6)) * p;
		amp *= 0.5;
	}
	return sum;
}

void sky() {
	float up = EYEDIR.y;
	vec3 color = mix(horizon, middle, smoothstep(0.0, 0.28, up));
	color = mix(color, zenith, smoothstep(0.2, 0.85, up));
	float toward = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
	color += glow * (pow(toward, glow_power) * 0.55 + pow(toward, glow_power * 9.0) * 0.8) * (1.0 - smoothstep(0.1, 0.9, up) * 0.5);
	if (up > 0.0) {
		vec2 p = EYEDIR.xz / (up + 0.16) * cloud_scale;
		vec2 warp = vec2(fbm(p * 0.9 + 3.1), fbm(p * 0.9 + 8.7));
		float d = fbm(p * vec2(0.9, 1.5) + warp * 0.55);
		float lit = fbm((p + LIGHT0_DIRECTION.xz * 0.16) * vec2(0.9, 1.5) + warp * 0.55);
		float mask = smoothstep(1.0 - cover, 1.0 - cover + 0.24, d) * smoothstep(0.015, 0.16, up);
		float bright = clamp(0.5 + (d - lit) * 4.5 + (1.0 - mask) * 0.35, 0.0, 1.0);
		vec3 cloud = mix(cloud_dark, cloud_light, bright) + glow * pow(toward, 5.0) * 0.5 * (1.1 - mask);
		color = mix(color, cloud, mask * 0.9);
	}
	color += LIGHT0_COLOR * smoothstep(cos(sun_size), cos(sun_size * 0.8), dot(EYEDIR, LIGHT0_DIRECTION)) * 4.0;
	// far woods
	float a = atan(EYEDIR.x, EYEDIR.z) * 60.0;
	float line = 0.018 + 0.022 * value(vec2(a * 0.12, 1.0)) + 0.012 * value(vec2(a * 0.9, 4.0)) + 0.009 * value(vec2(a * 4.0, 9.0)) + 0.004 * value(vec2(a * 14.0, 2.0));
	float woods = (1.0 - smoothstep(line - 0.0015, line + 0.0015, up)) * forest;
	color = mix(color, mix(forest_color, horizon, 0.35 + 0.3 * (1.0 - smoothstep(0.0, 0.05, up))), woods);
	COLOR = color;
}
