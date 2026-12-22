shader_type canvas_item;
render_mode unshaded, blend_disabled;
// Turns the picture of the vehicle from the sun into two soft covers.
uniform sampler2D sharp_map : filter_linear, repeat_disable;

const float SPAN = 5.4;

void fragment() {
	float near = 0.0;
	float wide = 0.0;
	float deep = 0.0;
	for (int i = 0; i < 40; i++) {
		float a = float(i) * 2.399963;
		vec2 o = vec2(cos(a), sin(a)) * sqrt((float(i) + 0.5) / 40.0);
		float d = textureLod(sharp_map, UV + o * 0.11 / SPAN, 0.0).r;
		float hit = clamp(d * 12.0, 0.0, 1.0);
		wide += hit;
		deep += d;
		if (i < 10) {
			near += clamp(textureLod(sharp_map, UV + o * 0.036 / SPAN, 0.0).r * 12.0, 0.0, 1.0);
		}
	}
	COLOR = vec4(near / 10.0, wide / 40.0, deep / 40.0, 1.0);
}
