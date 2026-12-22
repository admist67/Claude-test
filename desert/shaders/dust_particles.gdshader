shader_type particles;
// Dust thrown by a wheel. COLOR.r spin, COLOR.a opacity; CUSTOM.x ground height under the puff.
uniform vec3 push = vec3(0.0);
uniform vec3 wind = vec3(1.1, 0.0, 0.7);
uniform float strength = 1.0;
uniform float ground_height = 0.0;
uniform float size_from = 0.6;
uniform float size_to = 4.2;
uniform float rise = 1.15;
uniform float fall = 0.0;
uniform float drag = 1.7;
uniform float opacity = 1.0;

float rand(inout uint s) {
	s = s * 747796405u + 2891336453u;
	uint w = ((s >> ((s >> 28u) + 4u)) ^ s) * 277803737u;
	return float((w >> 22u) ^ w) / 4294967295.0;
}

void start() {
	uint s = NUMBER * 1973u + RANDOM_SEED;
	vec3 jitter = vec3(rand(s), rand(s), rand(s)) - 0.5;
	COLOR = vec4(rand(s), rand(s), strength * (0.6 + 0.4 * rand(s)), 0.0);
	CUSTOM = vec4(ground_height, 0.0, 0.0, 0.0);
	TRANSFORM = mat4(1.0);
	TRANSFORM[3].xyz = EMISSION_TRANSFORM[3].xyz + jitter * vec3(0.35, 0.1, 0.35) + vec3(0.0, size_from * 0.3, 0.0);
	VELOCITY = push * (0.6 + 0.8 * rand(s)) + vec3(jitter.x * 1.6, rise * (0.5 + rand(s)), jitter.z * 1.6);
	TRANSFORM[0].xyz *= size_from;
}

void process() {
	CUSTOM.y += DELTA / LIFETIME;
	float age = clamp(CUSTOM.y, 0.0, 1.0);
	VELOCITY += (wind - VELOCITY) * min(drag * DELTA, 1.0) * vec3(1.0, 0.7, 1.0);
	VELOCITY.y -= fall * DELTA;
	float size = mix(size_from, size_to, sqrt(age)) * (0.75 + 0.5 * COLOR.g);
	TRANSFORM[0].xyz = vec3(size, 0.0, 0.0);
	TRANSFORM[1].xyz = vec3(0.0, size, 0.0);
	TRANSFORM[2].xyz = vec3(0.0, 0.0, size);
	COLOR.a = opacity * COLOR.b * smoothstep(0.0, 0.08, age) * pow(1.0 - age, 1.4);
}
