shader_type spatial;
// A code editor seen from afar: rows of syntax-colored strokes, one row being typed, a blinking cursor.
// Close up (the code session) the real IDE from a SubViewport replaces it.
render_mode unshaded, fog_disabled, shadows_disabled;
uniform float energy = 2.0;
uniform float rows = 18.0;
uniform vec3 bg : source_color = vec3(0.067, 0.082, 0.165); // #11152a, IDE background
uniform float seed = 1.0;
uniform float line_time = 2.4; // s per typed line; 0 = nobody types
uniform float cursor_row = 9.0; // used when line_time is 0

float h(float n) { return fract(sin(n * 12.9898 + seed * 78.233) * 43758.5453); }
float line_len(float r) { return h(r * 4.1 + 9.0) < 0.14 ? 0.0 : 0.16 + h(r * 2.7 + 5.0) * 0.55; }
float indent(float r) { return floor(h(r * 1.3) * 3.5) * 0.05; }

void fragment() {
	vec2 uv = UV;
	vec3 col = bg;
	float tt = line_time > 0.0 ? TIME / line_time : 0.0;
	float cur = line_time > 0.0 ? mod(floor(tt), rows) : cursor_row;
	float typed = line_time > 0.0 ? fract(tt) : 1.0;
	if (uv.y < 0.075) {
		col = bg * 1.7;
		if (uv.x > 0.03 && uv.x < 0.22 && uv.y > 0.02) col = vec3(0.17, 0.19, 0.32);
		if (uv.x > 0.24 && uv.x < 0.40 && uv.y > 0.02) col = bg * 2.4;
	} else {
		float y = (uv.y - 0.09) / 0.91;
		float r = floor(y * rows);
		float fy = fract(y * rows);
		float bar = step(0.28, fy) * step(fy, 0.74);
		if (uv.x < 0.075) {
			if (uv.x > 0.025 && uv.x < 0.055 && bar > 0.5) col = vec3(0.22, 0.25, 0.38);
		} else {
			float x = uv.x - 0.10 - indent(r);
			float len = line_len(r);
			bool on_cur = abs(r - cur) < 0.5;
			if (on_cur) {
				col += vec3(0.04, 0.05, 0.10);
				len *= typed;
			}
			if (x > 0.0 && x < len && bar > 0.5) {
				float q = x * 8.0 + h(r) * 3.0;
				float t = floor(q);
				if (fract(q) < 0.84) {
					float k = h(r * 7.0 + t * 3.3);
					vec3 c = vec3(0.86, 0.89, 0.96);
					if (k < 0.22) c = vec3(1.0, 0.42, 0.64);
					else if (k < 0.40) c = vec3(0.36, 0.84, 1.0);
					else if (k < 0.52) c = vec3(1.0, 0.80, 0.38);
					else if (k < 0.62) c = vec3(0.52, 0.92, 0.56);
					if (h(r * 3.9 + 1.0) < 0.12) c = vec3(0.36, 0.43, 0.58);
					col = c;
				}
			}
			if (on_cur) {
				float cx = 0.10 + indent(r) + len + 0.01;
				float blink = step(0.5, fract(TIME * 1.6));
				if (uv.x > cx && uv.x < cx + 0.008 && fy > 0.15 && fy < 0.85) col = mix(col, vec3(1.0), blink);
			}
		}
	}
	ALBEDO = col * energy;
}
