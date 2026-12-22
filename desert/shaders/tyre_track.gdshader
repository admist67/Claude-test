shader_type spatial;
render_mode depth_draw_never, cull_disabled;
// A tyre print: pressed middle, raised shoulders, tread bars. Lit like the sand around it.
#include "haze.gdshaderinc"
#include "vehicle_shadow.gdshaderinc"

uniform int newest = 0;
uniform int total = 1;

varying vec3 world_pos;
varying vec4 tone;
varying vec4 info;          // sunlight, metres rolled, strip length, width
varying vec3 side;
varying vec3 along;
varying vec3 up;
varying float age;
varying float shade;

void vertex() {
	world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	// Lift with distance: far ground is coarser and would swallow the strip.
	world_pos.y += clamp(length(world_pos - CAMERA_POSITION_WORLD) * 0.0012, 0.0, 0.08);
	side = normalize(MODEL_MATRIX[0].xyz);
	up = normalize(MODEL_MATRIX[1].xyz);
	along = normalize(MODEL_MATRIX[2].xyz);
	tone = COLOR;
	info = INSTANCE_CUSTOM;
	age = float((newest - 1 - INSTANCE_ID + total) % total) / float(total);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(world_pos, 1.0);
}

void fragment() {
	float x = UV.x * 2.0 - 1.0;
	float metres = info.y - (UV.y - 0.5) * info.z;
	float dist = length(world_pos - CAMERA_POSITION_WORLD);
	float fine = 1.0 - smoothstep(10.0, 28.0, dist);
	float wide = abs(x);
	float bars = sin((metres + wide * 0.05) * 6.2832 / 0.11);
	float inside = 1.0 - smoothstep(0.66, 0.82, wide);
	float slope = (smoothstep(0.55, 0.75, wide) - 1.7 * smoothstep(0.78, 1.0, wide)) * sign(x);
	vec3 n = up - side * slope * 0.75 * tone.a - along * bars * inside * 0.42 * fine * tone.a;
	n = normalize(n);
	ALBEDO = tone.rgb * mix(1.0, 0.70 + 0.10 * bars * fine, inside * tone.a);
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	ROUGHNESS = 0.95;
	SPECULAR = 0.1;
	shade = info.x * vehicle_shade(world_pos);
	AO = vehicle_contact(world_pos);
	AO_LIGHT_AFFECT = 0.0;
	float edge = 1.0 - smoothstep(0.80, 1.0, wide);
	ALPHA = edge * clamp(tone.a * 1.1, 0.0, 0.92) * (1.0 - smoothstep(0.8, 1.0, age)) * (1.0 - smoothstep(70.0, 130.0, dist));
	FOG = haze(world_pos, CAMERA_POSITION_WORLD);
}

void light() {
	float lit = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	DIFFUSE_LIGHT += mix(lit, pow(lit, 0.62), 0.6) * ATTENUATION * shade * LIGHT_COLOR / PI;
}
