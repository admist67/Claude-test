// The shadow of the driven vehicle on whatever is around it (see vehicle_shadow.gd).
// soft map: r cover with a sharp edge, g with a wide one, b how close to the sun the vehicle is, times g.
global uniform mat4 vehicle_shadow;      // world → map uv, z grows towards the sun
global uniform mat4 vehicle_inverse;     // world → vehicle
uniform sampler2D vehicle_soft : filter_linear, repeat_disable, hint_default_black;

const float SHADOW_DEPTH = 12.0;

// 1 in the sun, 0 behind the vehicle. The edge gets softer away from it, as a real one does.
float vehicle_shade(vec3 p) {
	vec3 q = (vehicle_shadow * vec4(p, 1.0)).xyz;
	vec4 soft = textureLod(vehicle_soft, clamp(q.xy, 0.0, 1.0), 0.0);
	float behind = (soft.b / max(soft.g, 0.001) - q.z) * SHADOW_DEPTH;
	float cover = mix(soft.r, soft.g, smoothstep(0.4, 5.5, behind));
	return 1.0 - cover * smoothstep(-0.25, 0.0, behind) * smoothstep(26.0, 9.0, behind);
}

// The sky is hidden under the belly and beside the wheels.
float vehicle_contact(vec3 p) {
	vec3 q = (vehicle_inverse * vec4(p, 1.0)).xyz;
	vec2 out_of = max(abs(q.xz) - vec2(0.62, 1.35), vec2(0.0));
	return 1.0 - 0.72 * exp(-dot(out_of, out_of) * 5.0 - abs(q.y) * 1.3);
}
