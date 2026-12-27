shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, shadows_disabled;
// Lies over a find that somebody has just got: its edges glow and a band of light runs up it.
instance uniform float glow = 0.0;
uniform vec3 light : source_color = vec3(1.0, 0.66, 0.26);
uniform float high = 1.0;
varying float up;

void vertex() {
	up = VERTEX.y / high;
}

void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	float band = smoothstep(0.13, 0.0, abs(fract(up * 0.7 - TIME * 1.1) - 0.5));
	ALBEDO = light * glow * (0.012 + rim * 0.8 + band * 0.24);
}
