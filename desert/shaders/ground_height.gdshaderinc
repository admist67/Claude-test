// Height of the desert, the same numbers the physics uses.
uniform sampler2D height_map : repeat_disable, filter_nearest;

const float HALF = 2048.0;
const int LAST = 2047;

// Past the edge the map is mirrored, so the horizon never ends in a cut.
ivec2 fold(ivec2 i) {
	i = abs(i) % (2 * LAST);
	return min(i, 2 * LAST - i);
}

float texel(ivec2 i) {
	vec2 c = texelFetch(height_map, fold(i), 0).rg * 255.0;
	return (c.r * 256.0 + c.g) * 0.005 - 60.0;
}

float height_at(vec2 p) {
	vec2 g = (p + HALF) * 0.5;
	ivec2 i = ivec2(floor(g));
	vec2 f = g - floor(g);
	return mix(mix(texel(i), texel(i + ivec2(1, 0)), f.x), mix(texel(i + ivec2(0, 1)), texel(i + ivec2(1, 1)), f.x), f.y);
}
