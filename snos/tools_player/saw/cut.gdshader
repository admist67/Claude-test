shader_type spatial;
// A cut in stone: a dark slot with wet grit smeared along it. UV.x runs along the cut.
void fragment() {
	float off = abs(UV.y - 0.5) * 2.0;
	float ragged = 0.05 * sin(UV.x * 31.0 + VERTEX.x * 90.0) + 0.04 * sin(UV.x * 67.0 + VERTEX.y * 70.0);
	float slot = 1.0 - smoothstep(0.20, 0.28, off);
	float smear = (1.0 - smoothstep(0.35, 0.95, off + ragged)) * 0.55;
	ALBEDO = mix(vec3(0.16, 0.15, 0.14), vec3(0.008), slot);
	ROUGHNESS = mix(0.25, 1.0, slot);
	ALPHA = max(slot, smear);
}
