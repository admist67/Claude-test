class_name ParticlePool
extends GPUParticles3D
## A fixed number of particles that are thrown one by one. Old ones are never waited for.

const FLAGS := (
	EMIT_FLAG_POSITION
	| EMIT_FLAG_ROTATION_SCALE
	| EMIT_FLAG_VELOCITY
	| EMIT_FLAG_COLOR
	| EMIT_FLAG_CUSTOM
)


func _init(count: int, shape: Mesh, look: Material, motion: Dictionary) -> void:
	amount = count
	lifetime = 600.0  # each particle ends by its own clock
	emitting = false
	local_coords = false
	fixed_fps = 0
	interpolate = false
	cast_shadow = SHADOW_CASTING_SETTING_OFF
	visibility_aabb = AABB(Vector3(-100, -10, -100), Vector3(200, 80, 200))
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	shape.surface_set_material(0, look)
	draw_pass_1 = shape
	var process := ShaderMaterial.new()
	process.shader = load("res://effects/particle.gdshader")
	for key: String in motion:
		process.set_shader_parameter(key, motion[key])
	process_material = process


func throw(at: Vector3, velocity: Vector3, color: Color, life: float, size: float) -> void:
	var turn := Basis.from_euler(Vector3(randf(), randf(), randf()) * TAU)
	emit_particle(Transform3D(turn, at), velocity, color, Color(life, size, randf(), 0.0), FLAGS)


func throw_along(at: Vector3, velocity: Vector3, color: Color, life: float, size: float) -> void:
	var turn := Basis.looking_at(velocity.normalized(), Vector3(0.1, 0.9, 0.2).normalized())
	emit_particle(Transform3D(turn, at), velocity, color, Color(life, size, randf(), 0.0), FLAGS)
