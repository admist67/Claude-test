shader_type spatial;
render_mode specular_disabled;
// Blocks of flats on the horizon at dusk. UV is metres along the wall and above the ground, the
// colour is the paint of the house, its alpha a number of its own; UV2.x is 1 on what shines.
global uniform float wetness;
uniform vec3 evening : source_color = vec3(1.0, 0.62, 0.28);
uniform float lights = 1.5;
const float FLOOR = 2.9;
const float ROOM = 3.2;
varying flat float house;

void vertex() {
	house = COLOR.a;
}

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void fragment() {
	if (UV2.x > 0.5) {
		ALBEDO = vec3(0.0);
		EMISSION = COLOR.rgb * UV2.y;
	} else {
		vec2 cell = vec2(UV.x / ROOM, UV.y / FLOOR);
		vec2 room = floor(cell);
		vec2 at = fract(cell);
		vec2 soft = fwidth(cell);
		float wall = step(abs(UV.y), 900.0);
		// Every fourth column is a stack of balconies, its windows are wider.
		float balcony = step(mod(room.x + floor(house * 4.0), 4.0), 0.5);
		vec2 half_size = mix(vec2(0.22, 0.27), vec2(0.40, 0.20), balcony);
		vec2 off = abs(at - vec2(0.5, 0.56 + balcony * 0.12)) - half_size;
		vec2 pane = 1.0 - smoothstep(-soft * 0.7, soft * 0.7, off);
		float window = pane.x * pane.y * wall;
		vec2 edge = 1.0 - smoothstep(vec2(0.0), soft + 0.015, min(at, 1.0 - at));
		float seam = max(edge.x, edge.y) * wall * (1.0 - smoothstep(0.1, 0.4, max(soft.x, soft.y)));
		float lot = hash(room + house * 91.0);
		float lit = step(1.0 - 0.30 * (0.5 + house), lot) * window;
		vec3 paint = COLOR.rgb * mix(1.0, 0.82, balcony * step(at.y, 0.42)) * (1.0 - 0.30 * seam);
		ALBEDO = mix(paint * 0.82, vec3(0.05, 0.055, 0.075), window);
		float warm = fract(lot * 57.0);
		vec3 lamp = mix(evening, vec3(0.95, 0.86, 0.66), step(0.55, warm));
		lamp = mix(lamp, vec3(0.55, 0.72, 1.0), step(0.93, warm));
		EMISSION = lamp * lit * mix(0.55, 1.5, fract(lot * 31.0)) * lights;
	}
	ROUGHNESS = 1.0;
}
