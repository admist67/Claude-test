uniform highp sampler2D state_map : filter_nearest, repeat_disable;
uniform highp sampler2D slot_map : filter_nearest, repeat_disable;
// Copies of one building share a mesh; this tells their shards apart.
instance uniform int first_ident = 0;

// custom.x is the shard's number in its building, custom.yzw is where the vertex goes when the shard cracks or bends.
void fly(inout vec3 position, inout vec3 normal, inout vec3 tangent, vec4 custom, out float burnt) {
	int shard = first_ident + int(custom.x + 0.5);
	vec4 state = texelFetch(state_map, ivec2(shard % 128, shard / 128), 0);
	burnt = state.z;
	if (state.x < 0.0) {
		position = vec3(0.0, -1000.0, 0.0);
		return;
	}
	position += custom.yzw * state.y;
	if (state.x < 0.5) {  // still in its place, as most are
		return;
	}
	int slot = int(state.x + 0.5);
	ivec2 at = ivec2((slot % 32) * 3, slot / 32);
	vec4 x = texelFetch(slot_map, at, 0);
	vec4 y = texelFetch(slot_map, at + ivec2(1, 0), 0);
	vec4 z = texelFetch(slot_map, at + ivec2(2, 0), 0);
	vec4 p = vec4(position, 1.0);
	position = vec3(dot(x, p), dot(y, p), dot(z, p));
	normal = vec3(dot(x.xyz, normal), dot(y.xyz, normal), dot(z.xyz, normal));
	tangent = vec3(dot(x.xyz, tangent), dot(y.xyz, tangent), dot(z.xyz, tangent));
}
