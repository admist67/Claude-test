shader_type spatial;
// The KayKit city at night (merged meshes from tools/build_city.gd), lit by hand: moonlight,
// sodium street lamps from below, windows from the vertex colour.
// COLOR: r = window light (0 = dark glass), g = cold share (TV / office), b = glass flag,
// a = per-window phase. Non-glass vertices carry (0, 0, 0, 1).
// Bulbs: b = 2, r picks the colour: 0 street lamp, 0.5 headlight, 1 tail light.
render_mode unshaded, cull_back;

uniform sampler2D atlas : source_color, filter_linear_mipmap, repeat_disable;
uniform vec3 night : source_color = vec3(0.36, 0.38, 0.62);
uniform float night_level = 0.5;
uniform vec3 moon_dir = vec3(-0.35, 0.55, -1.0);
uniform vec3 lamp : source_color = vec3(1.0, 0.6, 0.28);
uniform float lamp_energy = 1.1;
uniform float lamp_spacing = 22.0;
uniform float lamp_z1 = -2.0;
uniform float lamp_z2 = -17.5;
uniform vec3 warm : source_color = vec3(1.0, 0.78, 0.45);
uniform vec3 cold : source_color = vec3(0.62, 0.78, 1.0);
uniform float window_energy = 2.2;
uniform vec3 fog_color : source_color = vec3(0.2, 0.15, 0.3);
uniform float fog_near = 40.0;
uniform float fog_far = 700.0;
uniform vec3 city_origin;  // set by view/night_city.gd: lamp rows are in city space

varying vec3 wpos;
varying vec3 wnrm;

float hash(float n) {
	return fract(sin(n * 91.345) * 47453.12);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 a = texture(atlas, UV).rgb;
	float moon = 0.45 + 0.55 * max(dot(wnrm, normalize(moon_dir)), 0.0);
	vec3 col = a * night * night_level * moon;
	// street lamps in two rows along x: pools on the street and the lower floors
	vec3 cp = wpos - city_origin;
	vec3 lp = vec3(0.0);
	for (int i = 0; i < 2; i++) {
		float lz = i == 0 ? lamp_z1 : lamp_z2;
		float dx = mod(cp.x + lamp_spacing * 0.5, lamp_spacing) - lamp_spacing * 0.5;
		vec3 d = vec3(dx, cp.y - 6.0, cp.z - lz);
		float fall = 1.0 / (1.0 + dot(d, d) * 0.045) * smoothstep(16.0, 3.0, cp.y);
		float facing = clamp(dot(wnrm, -normalize(d)) * 0.7 + 0.3, 0.0, 1.0);
		lp += lamp * fall * facing;
	}
	col += a * lp * lamp_energy;
	vec3 emit = vec3(0.0);
	if (COLOR.b > 1.5) {
		emit = (COLOR.r < 0.25 ? lamp : (COLOR.r < 0.75 ? vec3(1.0, 0.95, 0.85) : vec3(1.0, 0.1, 0.06))) * 6.0;
		col = vec3(0.0);
	} else if (COLOR.b > 0.5) {
		// glass: lit rooms glow, dark ones reflect the sky a little
		float lit = COLOR.r;
		float ph = COLOR.a * 97.0;
		// now and then a light goes off or on (period ~40 s, own phase per window)
		float era = floor(TIME / 40.0 + COLOR.a * 13.0);
		if (hash(ph + era) < 0.12) {
			lit = lit > 0.0 ? 0.0 : 0.6;
		}
		vec3 tint = mix(warm, cold, COLOR.g);
		float tv = COLOR.g > 0.85 ? 0.75 + 0.25 * sin(TIME * 7.0 + ph) * sin(TIME * 2.3 + ph * 1.7) : 1.0;
		emit = tint * lit * tv * window_energy * (0.75 + 0.25 * a.g);
		col = mix(col * 0.5, vec3(0.05, 0.07, 0.16), 0.6) + vec3(0.03, 0.04, 0.09) * (1.0 - UV.y);
		col *= lit > 0.0 ? 0.3 : 1.0;
	}
	float f = smoothstep(fog_near, fog_far, length(VERTEX));
	ALBEDO = mix(col + emit, fog_color, f);
}
