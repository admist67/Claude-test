extends Projectile
## Iron cannonball: goes through what is too weak for it, loses speed, then rolls and lies.

const MASS := 15.0
const RADIUS := 0.11
## Below this speed it is an ordinary heavy ball.
const SPENT := 9.0
const LIE_FOR := 40.0

var _through := 0


func _physics_process(delta: float) -> void:
	var left := delta
	for attempt in 4:  # it may meet several things in one tick
		var before := global_position
		var speed := velocity.length()
		var hit := _advance(left)
		if hit.is_empty():
			break
		left = maxf(left - before.distance_to(hit.position) / maxf(speed, 1.0), 0.0)
		if demolition.dent(hit, 0.5 * MASS * speed * speed):
			_become_heavy(hit.position + hit.normal * RADIUS)
			return
		if hit.collider:  # the ground
			demolition.fx.land(
				load("res://materials/destruct/brick.tres"), hit.position, 3000.0, 4.0, 0.1
			)
			velocity = velocity.bounce(hit.normal) * Vector3(0.6, 0.25, 0.6)
			_become_heavy(hit.position + hit.normal * RADIUS)
			return
		var energy := 0.5 * MASS * speed * speed * Tuning.value("cannon")
		_passed.append(hit.rid)
		velocity = demolition.pierce(hit, velocity, MASS, energy)
		_through += 1
		if velocity.length() < SPENT or _through > 12:
			_become_heavy(hit.position + hit.normal * RADIUS)
			return
		global_position = hit.position
	if global_position.length() > 180.0:
		queue_free()


func _become_heavy(at: Vector3) -> void:
	set_physics_process(false)
	var body := RigidBody3D.new()
	body.mass = MASS
	body.collision_layer = Demolition.SMALL_LAYER
	body.collision_mask = 1 | Structure.LAYER | Demolition.BIG_LAYER
	body.angular_damp = 1.2
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = RADIUS
	shape.shape = sphere
	body.add_child(shape)
	body.add_to_group(Demolition.RUBBLE)
	demolition.add_child(body)
	body.global_position = at
	body.linear_velocity = velocity.limit_length(8.0)
	body.reset_physics_interpolation()
	for child in get_children():
		child.reparent(body, false)
	get_tree().create_timer(LIE_FOR, false, true).timeout.connect(body.queue_free)
	queue_free()
