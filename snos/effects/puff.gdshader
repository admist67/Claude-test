shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
// Dust, smoke and fire sprites. COLOR.a above 1 means fire that burns out into smoke.
uniform sampler2D puffs : filter_linear_mipmap, repeat_disable;
uniform vec3 sunlit : source_color = vec3(1.0, 0.86, 0.66);
uniform vec3 shade : source_color = vec3(0.42, 0.42, 0.50);
varying flat vec4 particle;
varying vec4 paint;

void vertex() {
	particle = INSTANCE_CUSTOM;
	paint = COLOR;
	float grown = particle.y * mix(0.35, 1.0, 1.0 - pow(1.0 - particle.x, 3.0));
	float turn = particle.z * 6.28 + (particle.z - 0.5) * particle.x * 1.6;
	vec2 corner = mat2(vec2(cos(turn), sin(turn)), vec2(-sin(turn), cos(turn))) * VERTEX.xy * grown;
	vec3 at = (VIEW_MATRIX * MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
	MODELVIEW_MATRIX = mat4(1.0);
	VERTEX = at + vec3(corner, 0.0);
	float tile = floor(particle.z * 3.99);
	UV = (UV * 0.96 + 0.02 + vec2(mod(tile, 2.0), floor(tile / 2.0))) * 0.5;
}

void fragment() {
	vec4 puff = texture(puffs, UV);
	float fade = smoothstep(0.0, 0.06, particle.x) * pow(1.0 - particle.x, 1.4);
	float near = smoothstep(0.35, 1.6, -VERTEX.z);
	float fire = clamp(paint.a - 1.0, 0.0, 1.0);
	float heat = fire * clamp(1.15 - particle.x * 3.6 - (1.0 - puff.g) * 0.5, 0.0, 1.0);
	vec3 smoke = paint.rgb * mix(shade, sunlit, puff.r);
	ALBEDO = mix(smoke, mix(vec3(1.6, 0.30, 0.03), vec3(4.0, 2.3, 0.9), heat), smoothstep(0.02, 0.35, heat));
	ALPHA = puff.a * fade * near * min(paint.a, 1.0);
}
