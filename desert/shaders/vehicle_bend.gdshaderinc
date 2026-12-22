// The suspension bends with the wheels and the driver's hands follow the steering wheel, no bones.
uniform int role = 0;                 // 1 suspension, 2 driver
uniform vec3 wheel_center = vec3(-0.29, 0.915, -0.20);
uniform vec3 wheel_axis = vec3(0.0, 0.469, 0.883);

instance uniform vec4 travel = vec4(0.0);   // front left, front right, rear left, rear right
instance uniform float hands = 0.0;

float arm_share(vec3 p) {
	float side = abs(p.x);
	if (p.z < 0.0) {
		return clamp((side - 0.24) / 0.42, 0.0, 1.0) * (1.0 - clamp((p.y - 0.42) / 0.42, 0.0, 1.0) * step(side, 0.6));
	}
	float along = clamp((p.z - 0.5) / 0.62, 0.0, 1.0);
	return min(clamp((side - 0.16) / 0.42, 0.0, 1.0), along) * (1.0 - clamp((p.y - 0.47) / 0.55, 0.0, 1.0));
}

vec3 bend(vec3 p) {
	if (role == 1) {
		float lift = p.z < 0.0 ? (p.x < 0.0 ? travel.x : travel.y) : (p.x < 0.0 ? travel.z : travel.w);
		p.y += lift * arm_share(p);
	} else if (role == 2) {
		vec3 q = p - wheel_center;
		float a = hands * smoothstep(0.44, 0.22, length(q)) * smoothstep(0.79, 0.85, p.y);
		q = q * cos(a) + cross(wheel_axis, q) * sin(a) + wheel_axis * dot(wheel_axis, q) * (1.0 - cos(a));
		p = wheel_center + q;
	}
	return p;
}
