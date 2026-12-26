shader_type spatial;
render_mode depth_draw_never, shadows_disabled;
// Chalk on the ground: worn where feet and wheels have gone, gone at its rims.

uniform vec4 chalk : source_color = vec4(0.93, 0.80, 0.58, 1.0);
varying vec3 at;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(41.3, 289.1))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = smoothstep(0.0, 1.0, fract(p));
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float worn = noise(at.xz * 2.6) * 0.6 + noise(at.xz * 11.0) * 0.4;
	float rim = 1.0 - smoothstep(0.55, 1.0, abs(UV.x * 2.0 - 1.0));
	ALBEDO = chalk.rgb * mix(0.72, 1.0, worn);
	ALPHA = chalk.a * smoothstep(0.12, 0.5, worn) * rim * 0.9;
	ROUGHNESS = 1.0;
	SPECULAR = 0.1;
}
