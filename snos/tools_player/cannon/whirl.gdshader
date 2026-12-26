shader_type spatial;
// The air behind two balls that whirl about the middle: each draws a fading arc after itself.
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never;

uniform vec3 color : source_color = vec3(0.86, 0.82, 0.74);

void fragment() {
	vec2 at = UV * 2.0 - 1.0;
	float far = length(at);
	// Counted from the nearest ball backwards, 0 … 1 for half a turn.
	float behind = fract(atan(-at.y, at.x) / PI);
	behind = 1.0 - behind;
	float ball = smoothstep(0.80, 0.90, far) * (1.0 - smoothstep(0.96, 1.0, far));
	float chain = smoothstep(0.05, 0.75, far) * (1.0 - smoothstep(0.86, 0.90, far));
	ALBEDO = color;
	ALPHA = pow(1.0 - behind, 1.6) * (ball * 0.55 + chain * 0.17);
}
