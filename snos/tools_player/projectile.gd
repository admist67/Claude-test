class_name Projectile
extends Node3D
## Something fast that leaves a gun. It looks along its way every tick, so it never flies past a
## thin wall between two frames.

const MASK := 1 | Structure.LAYER | Demolition.BIG_LAYER | Demolition.SMALL_LAYER

var demolition: Demolition
var velocity := Vector3.ZERO
var gravity := 0.0
var _passed: Array[RID] = []


func launch(site: Demolition, from: Vector3, speed: Vector3) -> void:
	demolition = site
	velocity = speed
	add_to_group(Demolition.RUBBLE)
	site.add_child(self)
	global_position = from
	SurfaceLibrary.dress(self)
	_face()
	reset_physics_interpolation()


func _face() -> void:
	if velocity.length_squared() > 1.0:
		var up := Vector3.UP if absf(velocity.normalized().y) < 0.98 else Vector3.RIGHT
		global_basis = Basis.looking_at(velocity.normalized(), up)


## Moves on by one tick; returns what is in the way, if anything.
func _advance(delta: float) -> Dictionary:
	velocity.y -= gravity * delta
	var to := global_position + velocity * delta
	var query := PhysicsRayQueryParameters3D.create(global_position, to, MASK, _passed)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if hit.is_empty():
		global_position = to
		_face()
	return hit
