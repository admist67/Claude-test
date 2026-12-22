shader_type sky;
#include "haze.gdshaderinc"

uniform vec4 zenith : source_color;
uniform vec4 middle : source_color;
uniform vec4 cloud_light : source_color;
uniform vec4 cloud_dark : source_color;
uniform vec4 disc_color : source_color;
uniform float disc_energy = 8.0;
uniform float disc_size = 0.9;
uniform float glow_energy = 0.6;
uniform float clouds = 0.5;
uniform float cloud_stretch = 3.0;
uniform float cloud_angle = 0.4;
uniform float haze_band = 0.16;
uniform float stars = 0.0;
uniform sampler2D noise_map : repeat_enable, filter_linear_mipmap;

vec2 turn(vec2 p, float a) {
	return vec2(cos(a) * p.x + sin(a) * p.y, -sin(a) * p.x + cos(a) * p.y);
}

float hash(vec3 p) {
	return fract(sin(dot(p, vec3(127.1, 311.7, 74.7))) * 43758.5453);
}

void sky() {
	vec3 d = normalize(EYEDIR);
	float h = max(d.y, 0.0);
	float c = max(dot(d, sun_direction), 0.0);
	vec3 col = mix(middle.rgb, zenith.rgb, smoothstep(0.0, 0.75, pow(h, 0.62)));
	vec3 low = haze_tint(d);

	if (d.y > 0.0) {
		vec2 uv = turn(d.xz / (d.y + 0.16), cloud_angle);
		vec2 q = uv * vec2(0.075, 0.075 * cloud_stretch);
		vec4 warp = texture(noise_map, q * 0.35);
		float n = texture(noise_map, q + warp.xy * 0.16).r * 0.60 + texture(noise_map, q * 2.6 + warp.yx * 0.22).g * 0.27
				+ texture(noise_map, q * 6.5 + warp.xy * 0.1).b * 0.13;
		float edge = 0.66 - clouds * 0.34;
		float m = smoothstep(edge, edge + 0.24, n) * smoothstep(0.015, 0.16, d.y);
		float thick = smoothstep(edge + 0.08, edge + 0.36, n);
		vec3 cl = mix(cloud_light.rgb, cloud_dark.rgb, thick * 0.75);
		cl += disc_color.rgb * pow(c, 7.0) * 0.55 * (1.0 - thick * 0.6);
		col = mix(col, cl, m * 0.88);
		if (stars > 0.0) {
			vec3 g = floor(d * 210.0);
			float s = step(0.9975, hash(g)) * hash(g + 3.0);
			col += vec3(s) * stars * smoothstep(0.12, 0.55, d.y) * (1.0 - m);
		}
	}
	col = mix(low, col, 1.0 - exp(-h / haze_band));
	col += disc_color.rgb * (pow(c, 340.0) * 1.5 + pow(c, 28.0) * 0.35 + pow(c, 5.0) * 0.12) * glow_energy;
	float size = cos(radians(disc_size));
	if (!AT_CUBEMAP_PASS) {
		col += disc_color.rgb * smoothstep(size - 0.00006, size + 0.00004, dot(d, sun_direction)) * disc_energy;
	}
	COLOR = d.y < 0.0 ? mix(low, low * 0.55, smoothstep(0.0, 0.4, -d.y)) : col;
}
