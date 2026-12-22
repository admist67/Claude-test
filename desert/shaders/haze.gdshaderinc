// One air for the whole world: sky, sand, rocks and cars fade into the same haze.
global uniform vec4 haze_color : source_color;
global uniform vec4 haze_sun_color : source_color;
global uniform vec3 sun_direction;
global uniform float haze_density;
global uniform float haze_height;

vec3 haze_tint(vec3 dir) {
	float s = max(dot(normalize(vec3(dir.x, max(dir.y, 0.0), dir.z)), sun_direction), 0.0);
	return mix(haze_color.rgb, haze_sun_color.rgb, 0.35 * s * s + 0.65 * pow(s, 9.0));
}

vec4 haze(vec3 world_pos, vec3 camera_pos) {
	vec3 ray = world_pos - camera_pos;
	float dist = length(ray);
	float drop = ray.y / haze_height;
	float column = abs(drop) < 0.001 ? 1.0 : (1.0 - exp(-drop)) / drop;
	float thin = exp(-clamp(camera_pos.y / haze_height, -0.5, 20.0));   // the air clears with height
	return vec4(haze_tint(ray / dist), 1.0 - exp(-haze_density * thin * dist * column));
}
