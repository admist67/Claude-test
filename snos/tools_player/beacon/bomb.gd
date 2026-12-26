class_name Bomb
extends Projectile
## Falls out of the sky on a beacon, goes through roofs and ceilings and blows up beside it.

const MASS := 250.0
const HEIGHT := 62.0
const ASIDE := 17.0
const SPEED := 50.0
## Joules a ceiling gets from it, and how many layers it goes through at most.
const RAM := 26000.0
const LAYERS := 10

@export var energy := 95000.0
@export var radius := 3.7
@export var push := 13.0

var _target: Flare
var _aim := Vector3.ZERO
var _through := 0
## Seconds until it leaves the sky.
var _wait := 0.0


## Falls on a beacon, or on a place when there is none, from this side of it.
func drop(site: Worksite, target: Flare, at: Vector3, side: Vector3, later := 0.0) -> void:
	_target = target
	_aim = at
	_wait = later
	var from := _aim + side * ASIDE + Vector3.UP * HEIGHT
	launch(site, from, (_aim - from).normalized() * SPEED)
	if later <= 0.0:
		_whistle()


func _whistle() -> void:
	demolition.fx.sounds.play("whistle", _aim + Vector3.UP * 4.0, 1.7)


func _physics_process(delta: float) -> void:
	if _wait > 0.0:
		_wait -= delta
		if _wait <= 0.0:
			_whistle()
		return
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
	demolition.explode(
		at, energy * power, radius * Tuning.value("blast_radius"), push * sqrt(power)
	)
	if is_instance_valid(_target):
		_target.queue_free()
	queue_free()
