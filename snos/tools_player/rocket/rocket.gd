extends Projectile
## Speeds up on its engine, smokes and blows up on the first thing it meets.

const ENERGY := 48000.0
const RADIUS := 2.6
const PUSH := 11.0
const TOP_SPEED := 46.0
const ACCELERATION := 70.0
const LIFE := 4.0

var _age := 0.0


func _physics_process(delta: float) -> void:
	_age += delta
	velocity = velocity.normalized() * minf(velocity.length() + ACCELERATION * delta, TOP_SPEED)
	var hit := _advance(delta)
	demolition.fx.trail(global_position, Fx.SMOKE, 0.7, 0.42)
	if not hit.is_empty():
		_burst(hit.position + hit.normal * 0.12)
	elif _age > LIFE:
		_burst(global_position)


func _burst(at: Vector3) -> void:
	set_physics_process(false)
	var power := Tuning.value("blast")
	var radius := RADIUS * Tuning.value("blast_radius")
	demolition.explode(at, ENERGY * power, radius, PUSH * sqrt(power))
	queue_free()
