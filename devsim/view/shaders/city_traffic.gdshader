shader_type spatial;
// Car lights streaming along a far road or bridge: white headlights in one lane, red tail
// lights in the other. A flat strip; UV.x runs along it, UV.y across (two lanes).
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, fog_disabled;

uniform float length_m = 600.0;
uniform float speed = 16.0;
uniform float slot = 22.0;
uniform float density = 0.55;
uniform vec3 head : source_color = vec3(1.0, 0.93, 0.8);
uniform vec3 tail : source_color = vec3(1.0, 0.18, 0.1);
uniform float energy = 3.0;
uniform vec3 fog_color : source_color = vec3(0.2, 0.15, 0.3);
uniform float fog_far = 700.0;

float hash(float n) {
	return fract(sin(n * 78.233) * 43758.5453);
}

float lane(float x, float dir, float seed) {
	float s = x - TIME * speed * dir + seed * 1000.0;
	float id = floor(s / slot);
	float local = s - id * slot;
	float here = step(hash(id + seed), density);
	float at = 2.0 + hash(id * 1.37 + seed) * (slot - 4.0);
	float d = abs(local - at);
	return here * exp(-d * d * 0.9);
}

void fragment() {
	float x = UV.x * length_m;
	float y = UV.y;
	float a = lane(x, 1.0, 0.0) * exp(-pow((y - 0.27) * 9.0, 2.0));
	float b = lane(x, -1.0, 0.5) * exp(-pow((y - 0.73) * 9.0, 2.0));
	vec3 col = (head * a + tail * b) * energy;
	float fog = smoothstep(40.0, fog_far, length(VERTEX));
	ALBEDO = col * (1.0 - fog * 0.85);
}
