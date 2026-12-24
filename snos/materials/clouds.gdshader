shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Counted once by tools/bake_clouds.gd into textures/clouds.webp: the sky above the horizon seen
// from below, red is how thick the cloud is, green how bright. Far too slow to count every frame.
uniform vec3 sun = vec3(0.0, 0.3, 1.0);
uniform float cover = 0.45;
uniform float gap = 0.0;  // how much thinner they are round the sun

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

void fragment() {
	vec2 r = UV * 2.0 - 1.0;
	float up = (1.0 - dot(r, r)) / (1.0 + dot(r, r));
	vec2 p = r * (1.0 + up) / (max(up, 0.0) + 0.16);
	vec2 warp = vec2(fbm(p * 0.9 + 3.1), fbm(p * 0.9 + 8.7));
	float d = fbm(p * vec2(0.9, 1.5) + warp * 0.55);
	float lit = fbm((p + sun.xz * 0.16) * vec2(0.9, 1.5) + warp * 0.55);
	float toward = max(dot(vec3(r.x * (1.0 + up), up, r.y * (1.0 + up)), sun), 0.0);
	float thin = 1.0 - cover + gap * toward * toward * toward;
	float mask = smoothstep(thin, thin + 0.24, d);
	float bright = clamp(0.5 + (d - lit) * 4.5 + (1.0 - mask) * 0.35, 0.0, 1.0);
	COLOR = vec4(mask, bright, 0.0, 1.0);
}
