shader_type sky;
uniform vec3 zenith : source_color;
uniform vec3 middle : source_color;
uniform vec3 horizon : source_color;
uniform vec3 glow : source_color;
uniform vec3 cloud_light : source_color;
uniform vec3 cloud_dark : source_color;
uniform float sun_size = 0.022;
uniform float glow_power = 9.0;
uniform float forest = 1.0;
uniform vec3 forest_color : source_color;
// The dome seen from below, see clouds.gdshader.
uniform sampler2D clouds : filter_linear, repeat_disable;

float hash(float x) {
	return fract(sin(x * 127.1 + 311.7) * 43758.5453);
}

float bumps(float x) {
	float f = fract(x);
	return mix(hash(floor(x)), hash(floor(x) + 1.0), f * f * (3.0 - 2.0 * f));
}

void sky() {
	float up = EYEDIR.y;
	vec3 color = mix(horizon, middle, smoothstep(0.0, 0.28, up));
	color = mix(color, zenith, smoothstep(0.2, 0.85, up));
	float toward = max(dot(EYEDIR, LIGHT0_DIRECTION), 0.0);
	color += glow * (pow(toward, glow_power) * 0.55 + pow(toward, glow_power * 9.0) * 0.8) * (1.0 - smoothstep(0.1, 0.9, up) * 0.5);
	vec2 cloud = textureLod(clouds, EYEDIR.xz / (1.0 + max(up, 0.0)) * 0.5 + 0.5, 0.0).rg;
	float mask = cloud.r * smoothstep(0.015, 0.16, up);
	vec3 white = mix(cloud_dark, cloud_light, cloud.g) + glow * pow(toward, 5.0) * 0.5 * (1.1 - mask);
	color = mix(color, white, mask * 0.9);
	color += LIGHT0_COLOR * smoothstep(cos(sun_size), cos(sun_size * 0.8), dot(EYEDIR, LIGHT0_DIRECTION)) * 4.0;
	if (up < 0.07) {  // far woods
		float a = atan(EYEDIR.x, EYEDIR.z) * 60.0;
		float line = 0.018 + 0.022 * bumps(a * 0.12) + 0.012 * bumps(a * 0.9 + 50.0) + 0.009 * bumps(a * 4.0 + 90.0) + 0.004 * bumps(a * 14.0 + 20.0);
		float woods = (1.0 - smoothstep(line - 0.0015, line + 0.0015, up)) * forest;
		color = mix(color, mix(forest_color, horizon, 0.35 + 0.3 * (1.0 - smoothstep(0.0, 0.05, up))), woods);
	}
	COLOR = color;
}
