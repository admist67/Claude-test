// Which of the four sub-biomes a point belongs to: one weight per channel, blended across the borders.
uniform sampler2D biome_map : repeat_disable, filter_linear;
uniform vec4 biome_rect = vec4(-1.0, -1.0, 2.0, 2.0);
uniform vec4 band_a[4] : source_color;
uniform vec4 band_b[4] : source_color;
uniform vec4 band_c[4] : source_color;

vec4 biome_weights(vec2 p) {
	vec4 w = texture(biome_map, (p - biome_rect.xy) / biome_rect.zw);
	return w / max(w.x + w.y + w.z + w.w, 0.001);
}

vec3 blend4(vec4 c[4], vec4 w) {
	return c[0].rgb * w.x + c[1].rgb * w.y + c[2].rgb * w.z + c[3].rgb * w.w;
}
