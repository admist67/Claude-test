shader_type canvas_item;
// Tutorial spotlight: dims the frame except a rounded rect "hole" with a soft edge.
uniform vec4 hole = vec4(0.0); // x, y, w, h in the rect's pixels; w <= 0 — no hole
uniform vec2 rect_size = vec2(1600.0, 720.0);
uniform float radius = 18.0;
uniform float soft = 4.0;
uniform vec4 tint : source_color = vec4(0.03, 0.035, 0.09, 0.74);

void fragment() {
	vec2 p = UV * rect_size;
	float a = 1.0;
	if (hole.z > 0.0) {
		vec2 c = hole.xy + hole.zw * 0.5;
		vec2 q = abs(p - c) - hole.zw * 0.5 + radius;
		float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - radius;
		a = smoothstep(-soft, soft, d);
	}
	COLOR = vec4(tint.rgb, tint.a * a);
}
