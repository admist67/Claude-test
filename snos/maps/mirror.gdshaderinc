// What stands in the water upside down: the sky as in sky.gdshader and the biggest buildings.
uniform sampler2D clouds : filter_linear, repeat_disable;
uniform vec3 zenith : source_color;
uniform vec3 middle : source_color;
uniform vec3 horizon : source_color;
uniform vec3 glow : source_color;
uniform vec3 cloud_light : source_color;
uniform vec3 cloud_dark : source_color;
uniform vec3 to_sun = vec3(0.0, 1.0, 0.0);
uniform vec3 sun_light : source_color = vec3(1.0);
const int SOLIDS = 11;
uniform vec3 solid_low[SOLIDS];
uniform vec3 solid_high[SOLIDS];
uniform vec4 solid_color[SOLIDS] : source_color;  // alpha: how much of the wall is windows

vec3 sky_color(vec3 way) {
	vec3 color = mix(horizon, middle, smoothstep(0.0, 0.28, way.y));
	color = mix(color, zenith, smoothstep(0.2, 0.85, way.y));
	float toward = max(dot(way, to_sun), 0.0);
	color += glow * (pow(toward, 9.0) * 0.55 + pow(toward, 81.0) * 0.8);
	vec2 cloud = textureLod(clouds, way.xz / (1.0 + way.y) * 0.5 + 0.5, 0.0).rg;
	float mask = cloud.r * smoothstep(0.015, 0.16, way.y);
	vec3 white = mix(cloud_dark, cloud_light, cloud.g) + glow * pow(toward, 5.0) * 0.5 * (1.1 - mask);
	color = mix(color, white, mask * 0.9);
	return color + sun_light * smoothstep(0.9993, 0.9997, toward) * 4.0;
}

vec3 mirrored(vec3 from, vec3 way) {
	vec3 back = 1.0 / (way + vec3(1e-5));
	float nearest = 1000.0;
	vec3 seen = vec3(0.0);
	for (int i = 0; i < SOLIDS; i++) {
		vec3 a = (solid_low[i] - from) * back;
		vec3 b = (solid_high[i] - from) * back;
		vec3 enter = min(a, b);
		vec3 leave = max(a, b);
		float at = max(enter.x, enter.z);
		if (at > 0.0 && at < nearest && at < min(leave.y, min(leave.x, leave.z))) {
			nearest = at;
			bool side = enter.x > enter.z;
			float lit = side ? -sign(way.x) * to_sun.x : -sign(way.z) * to_sun.z;
			vec3 spot = from + way * at;
			float pane = step(0.5, fract((side ? spot.z : spot.x) / 3.6)) * step(0.35, fract(spot.y / 3.4));
			seen = solid_color[i].rgb * (mix(middle, horizon, 0.6) * 1.8 + sun_light * max(lit, 0.0) * 1.1);
			seen *= 1.0 - 0.75 * pane * solid_color[i].a;
		}
	}
	if (nearest < 1000.0) {
		return mix(horizon, seen, exp(-nearest * 0.006));
	}
	return sky_color(way);
}
