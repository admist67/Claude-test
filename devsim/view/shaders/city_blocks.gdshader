shader_type spatial;
// Procedural far city (tools/build_city.gd): panel blocks and towers drawn on plain boxes.
// UV = metres along the facade (x) and up from the street (y).
// COLOR: r = building seed, g = share of lit windows, b = style (0 panel block, 0.5 glass
// tower, 1 plain: no windows), a < 0.2 a red aviation beacon, a 0.2-0.5 a sodium lamp.
render_mode unshaded, cull_back;

uniform vec3 night : source_color = vec3(0.36, 0.38, 0.62);
uniform float night_level = 0.42;
uniform vec3 panel : source_color = vec3(0.62, 0.6, 0.7);
uniform vec3 tower : source_color = vec3(0.32, 0.38, 0.5);
uniform vec3 warm : source_color = vec3(1.0, 0.78, 0.45);
uniform vec3 cold : source_color = vec3(0.62, 0.78, 1.0);
uniform float window_energy = 2.0;
uniform vec2 cell = vec2(2.7, 2.9);
uniform vec3 moon_dir = vec3(-0.35, 0.55, -1.0);
uniform vec3 fog_color : source_color = vec3(0.2, 0.15, 0.3);
uniform float fog_near = 40.0;
uniform float fog_far = 700.0;

varying vec3 wnrm;

float hash2(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	float dist = length(VERTEX);
	float moon = 0.5 + 0.5 * max(dot(wnrm, normalize(moon_dir)), 0.0);
	vec3 col;
	vec3 emit = vec3(0.0);
	if (COLOR.a > 0.2 && COLOR.a < 0.5) {
		col = vec3(0.0);
		emit = vec3(1.0, 0.6, 0.28) * 4.0;
	} else if (COLOR.a < 0.2) {
		// aviation beacon: slow red blink, each one on its own beat
		float b = step(0.55, fract(TIME * 0.6 + COLOR.r * 7.0));
		col = vec3(0.12, 0.02, 0.02);
		emit = vec3(1.0, 0.12, 0.08) * 5.0 * b;
	} else if (wnrm.y > 0.5) {
		col = vec3(0.05, 0.055, 0.1);  // flat roofs
	} else {
		bool glass = COLOR.b > 0.25 && COLOR.b < 0.75;
		vec3 wall = (glass ? tower : panel) * night * night_level * moon;
		col = wall;
		if (COLOR.b < 0.75) {
			vec2 c = vec2(glass ? 2.0 : cell.x, glass ? 3.6 : cell.y);
			vec2 id = floor(UV / c);
			vec2 f = fract(UV / c);
			// panel seams between floors
			col *= glass ? 1.0 : mix(0.82, 1.0, step(0.06, f.y));
			vec2 win = glass ? vec2(0.08, 0.15) : vec2(0.22, 0.3);
			bool in_win = f.x > win.x && f.x < 1.0 - win.x && f.y > win.y && f.y < 0.86;
			if (id.y >= 1.0 && in_win) {
				float seed = COLOR.r * 251.0;
				float h = hash2(id + seed);
				// rooms switch on and off now and then
				float era = floor(TIME / 50.0 + hash2(id.yx + seed) * 9.0);
				float on = step(h, COLOR.g) * step(0.08, hash2(id + era + seed));
				float cs = hash2(id * 1.7 + seed);
				vec3 tint = mix(warm, cold, step(glass ? 0.4 : 0.8, cs));
				col = vec3(0.04, 0.05, 0.11);
				emit = tint * on * window_energy * (0.55 + 0.45 * hash2(id + 3.1));
				// far windows melt into dots, keep them from flickering into noise
				emit *= 1.0 - smoothstep(fog_far * 0.6, fog_far, dist) * 0.5;
			}
		}
	}
	float fog = smoothstep(fog_near, fog_far, dist);
	ALBEDO = mix(col + emit * (1.0 - fog * 0.7), fog_color, fog);
}
