class_name Iron
extends Projectile
## The weight of a pile driver, five tons of cast iron. It falls from high up, takes along what is
## under it, floor after floor, and lies where it came to rest.

const LYING := &"irons"
const LIES := preload("res://tools_player/beacon/iron_lying.tscn")
## So many lie on a map at once.
const MOST := 2
const MASS := 5000.0
const HEIGHT := 72.0
const SPEED := 17.0
const WIDE := 0.5
## From its middle down to its foot.
const FOOT := 0.62
## Joules a floor may cost it, about what it brings along, and the share of its speed that it loses
## with one at most.
const RAM := 900000.0
const BRAKES := 0.35
## Slower than this it goes through nothing any more.
const SPENT := 5.0
const MEETINGS := 5
## Metres and joules of what flies aside where it lands.
const NEAR := 2.2
const SPLASH := 4000.0
## Kilograms of a loose thing that it only pushes out of its way.
const TRIFLE := 500.0
const RING := 14

var _target: Flare
var _tilt := Vector3.ZERO


func drop(site: Worksite, target: Flare) -> void:
	_target = target
	gravity = 9.8
	_passed.append(target.get_rid())
	launch(site, target.global_position + Vector3.UP * HEIGHT, Vector3.DOWN * SPEED)
	site.fx.sounds.play("iron_fall", target.global_position + Vector3.UP * 5.0, 1.8)
	_tilt = Vector3(randf_range(-0.12, 0.12), randf() * TAU, randf_range(-0.12, 0.12))
	global_basis = Basis.from_euler(_tilt)
	reset_physics_interpolation()


## It hangs upright, whichever way it goes.
func _face() -> void:
	pass


func _physics_process(delta: float) -> void:
	if is_instance_valid(_target) and global_position.y > _target.global_position.y + 12.0:
		global_position.x = _target.global_position.x
		global_position.z = _target.global_position.z
	velocity.y -= gravity * delta
	var step := -velocity.y * delta
	for meeting in MEETINGS:
		var foot := global_position + Vector3.DOWN * FOOT
		var hit := _under(foot, step)
		if hit.is_empty():
			break
		step = maxf(step - (foot.y - hit.position.y), 0.0)
		global_position.y = hit.position.y + FOOT
		if hit.collider and not _push_off(hit):
			_land(hit)
			return
		_passed.append(hit.rid)
		if not hit.collider and not _break_through(hit):
			_land(hit)
			return
	global_position.y -= step


## What its broad foot meets first within so many metres.
func _under(foot: Vector3, step: float) -> Dictionary:
	var space := get_world_3d().direct_space_state
	var first := {}
	for i in 5:
		var aside := Vector3.ZERO
		if i:
			aside = Vector3(WIDE * 0.8, 0, 0).rotated(Vector3.UP, i * TAU / 4.0)
		var from := foot + aside + Vector3.UP * 0.3
		var query := PhysicsRayQueryParameters3D.create(
			from, from + Vector3.DOWN * (step + 0.3), MASK, _passed
		)
		var hit := space.intersect_ray(query)
		if hit and (first.is_empty() or hit.position.y > first.position.y + 0.01):
			first = hit
			first.position -= aside
	return first


## Something loose that belongs to no building. Returns false if it is not that, but the ground.
func _push_off(hit: Dictionary) -> bool:
	if demolition.dent(hit, RAM):
		return true
	var body := hit.collider as RigidBody3D
	if body == null or body.mass > TRIFLE:
		return false
	body.apply_central_impulse(Vector3(randfn(0.0, 2.0), -3.0, randfn(0.0, 2.0)) * body.mass)
	return true


## Returns false if it does not go on.
func _break_through(hit: Dictionary) -> bool:
	var stuff := demolition.material_at(hit)
	var left := demolition.bore(hit, velocity, MASS, WIDE, RAM)
	var given: float = hit.weighs / (MASS + hit.weighs) + (RAM - maxf(left, 0.0)) / RAM * 0.5
	velocity *= 1.0 - minf(given, BRAKES)
	if hit.weighs > 60.0:
		demolition.fx.land(stuff, hit.position, 6000.0, 6.0, 0.4)
	return left > 0.0 and -velocity.y > SPENT


func _land(hit: Dictionary) -> void:
	set_physics_process(false)
	var at: Vector3 = hit.position
	var force := clampf(-velocity.y / 35.0, 0.2, 1.2)
	var fx := demolition.fx
	fx.sounds.play("iron_land", at, 2.0 * force)
	fx.shaken.emit(at, 1.1 * force)
	var stone: DestructMaterial = load("res://materials/destruct/concrete.tres")
	fx.land(stone, at, 9000.0, 9.0, 1.0)
	for i in RING:
		var way := Vector3.RIGHT.rotated(Vector3.UP, i * TAU / RING + randf_range(-0.2, 0.2))
		var flat := way * 7.0 * force + Vector3.UP * 0.4
		fx.dust(stone, at + way * 0.7 + Vector3.UP * 0.15, flat, 1.5 * force, 1)
		if i % 2 == 0:
			fx.crumble(stone, at + way * 0.6, way * 5.0 * force + Vector3.UP * 4.0, 0.003)
	_throw_aside(at, force)
	_lie_down(at)
	if is_instance_valid(_target):
		_target.queue_free()


## What lies round the place is thrown up by the blow.
func _throw_aside(at: Vector3, force: float) -> void:
	var ball := SphereShape3D.new()
	ball.radius = NEAR
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = ball
	query.transform.origin = at
	query.collision_mask = Demolition.BIG_LAYER | Demolition.SMALL_LAYER
	for part in get_world_3d().direct_space_state.intersect_shape(query, 16):
		var spot := demolition.ride(part.merged({"position": at}))
		if spot.is_empty():
			continue
		var frame: Variant = demolition.ride_transform(spot)
		if frame == null:
			continue
		part.position = (frame as Transform3D) * (spot.structure as Structure).center[spot.shard]
		part.normal = Vector3.UP
		var way: Vector3 = (part.position - at) * Vector3(1, 0, 1)
		way = (way.normalized() + Vector3.UP * 0.6).normalized()
		demolition.strike(part, way, SPLASH * force, 0.4, 4.0 * force, true)


## From now on it is a thing among others: it tips over and rolls a little.
func _lie_down(at: Vector3) -> void:
	var lying := get_tree().get_nodes_in_group(LYING)
	if lying.size() >= MOST:
		lying[0].queue_free()
	var body: RigidBody3D = LIES.instantiate()
	body.add_to_group(Demolition.RUBBLE)
	body.add_to_group(LYING)
	demolition.add_child(body)
	body.global_transform = Transform3D(global_basis, at + Vector3.UP * (FOOT + 0.03))
	body.linear_velocity = Vector3.UP * 1.6
	body.angular_velocity = Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * 1.5
	body.reset_physics_interpolation()
	SurfaceLibrary.dress(body)
	queue_free()
