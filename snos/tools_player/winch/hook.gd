class_name GrapplingHook
extends Projectile
## The hook of the winch: flies on its cable, bites into the first thing it meets and rides on it.

## What it holds, see Worksite.grip(); empty while it flies.
var rider := {}
## It also takes things that are no part of a building.
var takes_things := false
## Which way the surface looks that it bit into.
var normal := Vector3.UP
## Nothing to bite: it flew too far or met the ground.
var missed := false

var _reach := 0.0
var _start := Vector3.ZERO
var _home := Transform3D.IDENTITY


func shoot(site: Worksite, from: Vector3, speed: Vector3, farthest: float) -> void:
	_reach = farthest
	_start = from
	gravity = 3.0
	launch(site, from, speed)


func _physics_process(delta: float) -> void:
	if rider or missed:
		return
	var hit := _advance(delta)
	if hit.is_empty():
		missed = global_position.distance_to(_start) > _reach
		return
	global_position = hit.position
	normal = hit.normal
	rider = demolition.grip(hit) if takes_things else demolition.ride(hit)
	if rider.is_empty():
		missed = true
		demolition.fx.hit(
			load("res://materials/destruct/brick.tres"), hit.position, hit.normal, 200.0
		)
		return
	var material := demolition.material_at(hit)
	if rider.has("thing"):
		material = (rider.thing as Thing).made_of
	demolition.fx.hit(material, hit.position, hit.normal, 400.0)
	demolition.fx.sounds.play("hook_bite", hit.position, 1.2)
	var frame: Variant = demolition.ride_transform(rider)
	_home = (frame as Transform3D).affine_inverse() * global_transform


## Goes with what it holds. Returns false once that is gone.
func follow() -> bool:
	var frame: Variant = demolition.ride_transform(rider)
	if frame == null:
		return false
	global_transform = (frame as Transform3D) * _home
	return true
