shader_type particles;
// One program for dust, chips and sparks. Every particle is sent by hand with
// CUSTOM = (life in seconds, size, seed, 0); the drawing shader reads (age 0…1, size, seed).
uniform float gravity = 9.8;
uniform float drag = 0.1;
uniform float ground = 0.02;
uniform float bounce = 0.3;
uniform float swirl = 0.0;
uniform float tumble = 8.0;

void start() {
	USERDATA1 = vec4(0.0, CUSTOM.x, 0.0, 0.0);
	CUSTOM = vec4(0.0, CUSTOM.y, CUSTOM.z, 0.0);
}

void process() {
	USERDATA1.x += DELTA;
	CUSTOM.x = USERDATA1.x / max(USERDATA1.y, 0.01);
	if (CUSTOM.x >= 1.0) {
		ACTIVE = false;
	}
	VELOCITY.y -= gravity * DELTA;
	VELOCITY *= exp(-drag * DELTA);
	vec3 p = TRANSFORM[3].xyz;
	VELOCITY += vec3(sin(p.y * 1.7 + CUSTOM.z * 20.0 + TIME), 0.0, cos(p.x * 1.3 + CUSTOM.z * 31.0 + TIME * 0.8)) * swirl * DELTA;
	bool lies = p.y < ground + 0.01 && VELOCITY.y < 0.0;
	if (lies) {
		TRANSFORM[3].y = ground;
		VELOCITY = vec3(VELOCITY.x * 0.55, -VELOCITY.y * bounce, VELOCITY.z * 0.55);
		if (VELOCITY.y < 0.5) {
			VELOCITY.y = 0.0;
		}
	}
	float turn = tumble * (0.4 + CUSTOM.z) * min(length(VELOCITY) * 0.4, 1.5) * DELTA;
	if (turn > 0.0001) {
		vec3 axis = normalize(vec3(CUSTOM.z - 0.4, 0.6, 0.7 - CUSTOM.z));
		float c = cos(turn), s = sin(turn), k = 1.0 - c;
		mat3 spin = mat3(
			vec3(c + axis.x * axis.x * k, axis.y * axis.x * k + axis.z * s, axis.z * axis.x * k - axis.y * s),
			vec3(axis.x * axis.y * k - axis.z * s, c + axis.y * axis.y * k, axis.z * axis.y * k + axis.x * s),
			vec3(axis.x * axis.z * k + axis.y * s, axis.y * axis.z * k - axis.x * s, c + axis.z * axis.z * k)
		);
		mat3 now = spin * mat3(TRANSFORM[0].xyz, TRANSFORM[1].xyz, TRANSFORM[2].xyz);
		TRANSFORM[0].xyz = now[0];
		TRANSFORM[1].xyz = now[1];
		TRANSFORM[2].xyz = now[2];
	}
}
