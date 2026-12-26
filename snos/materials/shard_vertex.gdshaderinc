uniform highp sampler2D state_map : filter_nearest, repeat_disable;
uniform highp sampler2D slot_map : filter_nearest, repeat_disable;
uniform highp sampler2D trim_map : filter_nearest, repeat_disable;
// Copies of one building share a mesh; this tells their shards apart.
instance uniform int first_ident = 0;
// How far the time is between the last two ticks of the physics.
global uniform float slot_part;
// A machine shakes everything round this point, by so many metres.
global uniform vec4 tremor;

// custom.x is the shard's number in its building, custom.yzw is where the vertex goes when the shard cracks or bends.
void fly(inout vec3 position, inout vec3 normal, inout vec3 tangent, vec4 custom, out float burnt) {
	int shard = first_ident + int(custom.x + 0.5);
	vec4 state = texelFetch(state_map, ivec2(shard % 128, shard / 128), 0);
	burnt = state.a;
	int slot = int(state.r * 255.0 + 0.5) + int(state.g * 255.0 + 0.5) * 256;
	if (slot == 65535) {
		position = vec3(0.0, -1000.0, 0.0);
		return;
	}
	position += custom.yzw * state.b * state.b * 0.15;
	if (slot >= 32768) {  // one end of a board: what lies beyond the cut is drawn back to it
		slot -= 32768;
		vec4 trim = texelFetch(trim_map, ivec2(slot % 32, slot / 32), 0);
		vec3 axis = vec3(trim.x, sqrt(max(1.0 - dot(trim.xy, trim.xy), 0.0)), trim.y);
		float along = dot(position, axis);
		position += axis * (clamp(along, trim.z, trim.w) - along);
	}
	if (slot == 0) {  // still in its place, as most are
		return;
	}
	ivec2 was = ivec2((slot % 32) * 3, slot / 32);
	ivec2 now = was + ivec2(0, 64);
	vec4 x = mix(texelFetch(slot_map, was, 0), texelFetch(slot_map, now, 0), slot_part);
	vec4 y = mix(texelFetch(slot_map, was + ivec2(1, 0), 0), texelFetch(slot_map, now + ivec2(1, 0), 0), slot_part);
	vec4 z = mix(texelFetch(slot_map, was + ivec2(2, 0), 0), texelFetch(slot_map, now + ivec2(2, 0), 0), slot_part);
	vec4 p = vec4(position, 1.0);
	position = vec3(dot(x, p), dot(y, p), dot(z, p));
	normal = vec3(dot(x.xyz, normal), dot(y.xyz, normal), dot(z.xyz, normal));
	tangent = vec3(dot(x.xyz, tangent), dot(y.xyz, tangent), dot(z.xyz, tangent));
}

// How far a vertex is off its place while it is shaken. Each shard shakes in its own time.
vec3 shiver(mat4 model, vec3 position, float number, float time) {
	if (tremor.w <= 0.0) {
		return vec3(0.0);
	}
	float near = 1.0 - distance((model * vec4(position, 1.0)).xyz, tremor.xyz) / 2.6;
	float phase = float(first_ident) + number;
	return sin(time * vec3(83.0, 71.0, 97.0) + phase * vec3(2.4, 4.1, 1.7)) * tremor.w * clamp(near, 0.0, 1.0);
}
