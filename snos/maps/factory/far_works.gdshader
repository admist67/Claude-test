shader_type spatial;
render_mode specular_disabled;
// Works on the horizon: dark blocks with rows of windows, the haze of the scene does the rest.
varying vec3 world;
varying vec3 face;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	face = NORMAL;
}

void fragment() {
	float floors = step(0.62, fract(world.y / 3.3)) * step(0.5, fract((world.x + world.z) / 2.4));
	float walls = 1.0 - step(0.5, face.y);
	ALBEDO = vec3(0.20, 0.17, 0.155) * (1.0 - 0.45 * floors * walls);
	ROUGHNESS = 1.0;
}
