class_name Charge
extends Projectile
## One charge on the map. It stays where it was put and rides along with what it sits on; a sticky
## one can be thrown and sticks to the first thing it touches, a shaped one blows into the wall.

const JET := preload("res://tools_player/charge/jet.tscn")
const ENERGY := 42000.0
const RADIUS := 2.5
const PUSH := 11.0
## The middle of the charge above the surface it sits on, and the mouth of the cone.
const MIDDLE := 0.06
const MOUTH := 0.12
const WEIGHT := 9.8
## Radians per second in the air; how fast it turns its foot to the surface and stops trembling.
const TUMBLES := 9.0
const TURNS := 34.0
const CALMS := 9.0
const FLABBY := 0.34
## Seconds between two blinks of its lamp, and how long one is.
const BLINKS := 0.9
const BLINK := 0.12
const BELOW := -8.0
## What leans less than this is a wall.
const STEEP := 0.6
## Whatever the player sees flatter than this only holds the charge and is not its target.
const GLANCING := 0.3

## The modification of the tool it was made with, or nothing.
@export var kind := &""

var _rider := {}
var _body: Node3D
## Not told by _body: what has been freed looks like nothing.
var _on_body := false
var _home := Transform3D.IDENTITY
var _spin := Vector3.ZERO
var _turn := Quaternion.IDENTITY
var _sits := 0.0

@onready var _model: Node3D = $Model
@onready var _lamp: Node3D = get_node_or_null(^"Model/Lamp")


func _ready() -> void:
	set_physics_process(false)


## By hand, as the player holds it.
func put(site: Worksite, hit: Dictionary, eyes: Basis) -> void:
	demolition = site
	site.add_child(self)
	SurfaceLibrary.dress(self)
	if kind == &"shaped":
		hit.normal = _level(hit.normal, eyes.z)
	_sit(hit, eyes.y if absf(hit.normal.y) < 0.8 else -eyes.z)
	site.fx.sounds.play("place", hit.position, 0.8)


## Where the back of a shaped charge looks: a sill must not lead it down, nor a round log up.
func _level(out: Vector3, back: Vector3) -> Vector3:
	var to := out if out.dot(back) > GLANCING else back
	return (to * Vector3(1, 0, 1)).normalized() if absf(to.y) < STEEP else to


func fling(site: Worksite, from: Transform3D, speed: Vector3) -> void:
	gravity = WEIGHT
	launch(site, from.origin, speed)
	global_basis = from.basis.orthonormalized()
	reset_physics_interpolation()
	_spin = Vector3(randf_range(0.7, 1.0), randf_range(-0.5, 0.5), randf_range(-0.3, 0.3))
	_spin = from.basis.orthonormalized() * _spin * -TUMBLES
	set_physics_process(true)


func blow() -> void:
	var power := Tuning.value("blast")
	if kind == &"shaped":
		var jet: Projectile = JET.instantiate()
		var way := -global_basis.y
		jet.call(&"burn", demolition, global_position - way * MOUTH, way, power)
	else:
		var at := global_position + global_basis.y * MIDDLE
		var radius := RADIUS * Tuning.value("blast_radius")
		demolition.explode(at, ENERGY * power, radius, PUSH * sqrt(power))
	queue_free()


## It tumbles instead of looking where it flies.
func _face() -> void:
	pass


func _physics_process(delta: float) -> void:
	global_basis = Basis(_spin.normalized(), _spin.length() * delta) * global_basis
	var hit := _advance(delta)
	if hit:
		_turn = global_basis.get_rotation_quaternion()
		_sit(hit, Vector3.UP if absf(hit.normal.y) < 0.8 else velocity)
		_turn = global_basis.get_rotation_quaternion().inverse() * _turn
		demolition.fx.sounds.play("splat", hit.position, 1.3)
	elif global_position.y < BELOW:
		queue_free()


## Stays here, its foot to the surface; `up` is where its top looks on a wall.
func _sit(hit: Dictionary, up: Vector3) -> void:
	set_physics_process(false)
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	var out: Vector3 = hit.normal
	var side := out.cross(up)
	side = side.normalized() if side.length() > 0.01 else Vector3.RIGHT
	global_transform = Transform3D(
		Basis(side.cross(out), out, side).orthonormalized(), hit.position
	)
	_sits = 0.0
	_rider = demolition.ride(hit)
	_body = hit.collider as RigidBody3D
	_on_body = _body != null
	var now: Variant = _ground()
	_home = (now as Transform3D).affine_inverse() * global_transform


## Where the thing it sits on is by now; null if that is gone.
func _ground() -> Variant:
	if _rider:
		return demolition.ride_transform(_rider)
	if not _on_body:
		return Transform3D.IDENTITY
	return _body.global_transform if is_instance_valid(_body) else null


func _process(delta: float) -> void:
	_sits += delta
	if _lamp:
		_lamp.visible = fmod(_sits, BLINKS) < BLINK
	if is_physics_processing() or demolition == null:
		return
	var now: Variant = _ground()
	if now != null:
		global_transform = (now as Transform3D) * _home
	elif kind:  # nothing to hold on to: it falls on and sticks again
		_let_go()
		return
	if kind == &"sticky" and _sits < 1.0:
		var left := exp(-CALMS * _sits)
		var tall := 1.0 - FLABBY * left * cos(_sits * 30.0)
		var turn := Basis(Quaternion.IDENTITY.slerp(_turn, exp(-TURNS * _sits)))
		_model.basis = Basis.from_scale(Vector3(1.0 / sqrt(tall), tall, 1.0 / sqrt(tall))) * turn


func _let_go() -> void:
	_rider = {}
	_body = null
	_turn = Quaternion.IDENTITY
	gravity = WEIGHT
	velocity = Vector3.DOWN * 0.5
	global_position += global_basis.y * 0.05
	_spin = global_basis.x * 2.0
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_INHERIT
	reset_physics_interpolation()
	set_physics_process(true)
