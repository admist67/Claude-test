class_name Rocket
extends Projectile
## Speeds up on its engine, smokes and blows up on the first thing it meets.

const TOP_SPEED := 46.0
const ACCELERATION := 70.0
const LIFE := 4.0

@export var energy := 48000.0
@export var radius := 2.6
@export var push := 11.0
## Size of the smoke behind it.
@export var smoke := 0.7

var _age := 0.0


func _physics_process(delta: float) -> void:
	_burn(delta)
	var hit := _advance(delta)
	if not hit.is_empty():
		_burst(hit.position + hit.normal * 0.12)
	elif _age > LIFE:
		_burst(global_position)


func _burn(delta: float) -> void:
	_age += delta
	velocity = velocity.normalized() * minf(velocity.length() + ACCELERATION * delta, TOP_SPEED)
	demolition.fx.trail(global_position, Fx.SMOKE, smoke, 0.42)


func _burst(at: Vector3) -> void:
	set_physics_process(false)
	_explode(at)
	queue_free()


func _explode(at: Vector3) -> void:
	var power := Tuning.value("blast")
	demolition.explode(
		at, energy * power, radius * Tuning.value("blast_radius"), push * sqrt(power)
	)
