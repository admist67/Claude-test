// The long shadows of dunes and rocks are baked; small things on the ground read them here.
uniform sampler2D shade_map : repeat_disable, filter_linear, hint_default_white;

float baked_sun(vec2 p) {
	return textureLod(shade_map, p / 4096.0 + 0.5, 0.0).b;
}
