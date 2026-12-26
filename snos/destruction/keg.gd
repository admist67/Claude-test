class_name Keg
extends RigidBody3D
## A barrel of fuel that the player has put somewhere. It falls with the floor under it; fire, a
## blast nearby, a good blow or a hard landing sets it off.

const STEEL: DestructMaterial = preload("res://materials/destruct/metal.tres")
const ENERGY := 54000.0
const RADIUS := 2.8
const PUSH := 12.0
## Joules of blows it stands, and the change of speed that a landing may cost it.
const STANDS := 900.0
const LANDS := 5.6
## Seconds from a leak, from a blast nearby and from a burning fuse to the end.
const LEAKS := Vector2(1.5, 2.1)
const CATCHES := Vector2(0.16, 0.5)
const FUSE := 0.55
## A blast sets others off as far as this share of its radius.
const HEAT := 1.35
## Ticks between two of them: together they would be one blow for the ears and the phone.
const RIPPLE := 9
const LID := 0.62
const NEVER := INF

static var _free_at := 0

## What its blast has of that of a barrel full of fuel.
@export var share := 1.0

var _site: Worksite
var _left := NEVER
var _blows := 0.0
var _was := Vector3.ZERO
var _heard := 0.0


func stand(site: Worksite, place: Transform3D) -> void:
	_site = site
	add_to_group(Demolition.RUBBLE)
	site.add_child(self)
	SurfaceLibrary.dress(self)
	global_transform = place
	reset_physics_interpolation()
	site.blasted.connect(_on_blast)


func burning() -> bool:
	return _left < NEVER


## Sets it on fire: so many seconds are left, or fewer if it burns already.
func light(seconds: float) -> void:
	if not burning():
		_site.fx.sounds.play("hiss", global_position, 1.1, 0.85)
	_left = minf(_left, seconds)


func hurt(energy: float) -> void:
	_blows += energy
	if _blows >= STANDS:
		light(randf_range(LEAKS.x, LEAKS.y))


func _on_blast(point: Vector3, radius: float) -> void:
	var away := global_position + Vector3.UP * 0.3 - point
	if away.length() < radius * HEAT:
		light(randf_range(CATCHES.x, CATCHES.y))
		apply_central_impulse((away.normalized() + Vector3.UP * 0.5) * mass * 2.5)


func _physics_process(delta: float) -> void:
	_heard -= delta
	var jolt := (linear_velocity - _was).length()
	_was = linear_velocity
	if jolt > 1.6 and _heard <= 0.0:
		_heard = 0.2
		_site.fx.sounds.play("barrel_set", global_position, minf(jolt * 0.25, 1.3), 1.0)
	if jolt > LANDS:
		light(randf_range(LEAKS.x, LEAKS.y))
	if global_position.y < -8.0:
		queue_free()
	if not burning():
		return
	_left -= delta
	if Engine.get_physics_frames() % 3 == get_index() % 3:
		_show_fire(global_transform * Vector3(0, LID, 0))
	if _left <= 0.0 and Engine.get_physics_frames() >= _free_at:
		_free_at = Engine.get_physics_frames() + RIPPLE
		_burst()


func _show_fire(at: Vector3) -> void:
	_site.fx.burn(at)


func _burst() -> void:
	set_physics_process(false)
	_site.blasted.disconnect(_on_blast)
	collision_layer = 0
	remove_from_group(Demolition.RUBBLE)
	var at := global_transform * Vector3(0, LID * 0.5, 0)
	at.y = maxf(at.y, 0.3)
	var power := Tuning.value("blast")
	var radius := RADIUS * Tuning.value("blast_radius")
	_site.explode(at, ENERGY * power * share, radius, PUSH * sqrt(power))
	_site.fx.fireball(at, radius)
	queue_free()
