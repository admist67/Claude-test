class_name Bomb
extends Projectile
## Falls out of the sky on a beacon, goes through roofs and ceilings and blows up beside it.

const ENERGY := 95000.0
const RADIUS := 3.7
const PUSH := 13.0
const MASS := 250.0
const HEIGHT := 62.0
const ASIDE := 17.0
const SPEED := 50.0
## Joules a ceiling gets from it, and how many layers it goes through at most.
const RAM := 26000.0
const LAYERS := 10

var _target: Flare
var _aim := Vector3.ZERO
var _through := 0


func drop(site: Worksite, target: Flare) -> void:
	_target = target
	_aim = target.global_position
	var side := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU) * ASIDE
	var from := _aim + side + Vector3.UP * HEIGHT
	launch(site, from, (_aim - from).normalized() * SPEED)
	site.fx.sounds.play("whistle", _aim + Vector3.UP * 4.0, 1.7)


func _physics_process(delta: float) -> void:
	if is_instance_valid(_target):
		_aim = _target.global_position
		if global_position.y > _aim.y + 6.0:  # the beacon may still roll
			velocity = (_aim - global_position).normalized() * velocity.length()
	var speed := velocity
	var left := delta
	for layer in 5:
		var before := global_position
		var hit := _advance(left)
		if global_position.y < _aim.y + 0.35 and hit.is_empty():
			_burst(global_position)
			return
		if hit.is_empty():
			return
		left = maxf(left - before.distance_to(hit.position) / speed.length(), 0.0)
		_through += 1
		if hit.collider or hit.position.y < _aim.y + 0.5 or _through > LAYERS:
			_burst(hit.position + hit.normal * 0.2)
			return
		_passed.append(hit.rid)
		demolition.pierce(hit, speed, MASS, RAM)
		global_position = hit.position


func _burst(at: Vector3) -> void:
	set_physics_process(false)
	at.y = maxf(at.y, 0.25)
	var power := Tuning.value("blast")
	var radius := RADIUS * Tuning.value("blast_radius")
	demolition.explode(at, ENERGY * power, radius, PUSH * sqrt(power))
	if is_instance_valid(_target):
		_target.queue_free()
	queue_free()
