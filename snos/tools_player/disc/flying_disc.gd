class_name FlyingDisc
extends Projectile
## A saw blade in flight: goes through wood and flies on, jumps off metal, stays in stone.

const RADIUS := 0.13
const SPIN := 48.0
## Joules it can spend on cutting, and what a piece on the way takes besides its joints: so many for
## a kilogram, a thin board less than a trunk.
const EDGE := 1500.0
const RUB := 6.0
const RUBS := Vector2(4.0, 40.0)
## Joules of a blow with its rim.
const DENT := 260.0
const STAB := 800.0
const SMASH := 420.0
## The rim reaches so far to both sides of its way.
const SIDE := 0.1
const MEETINGS := 9
const JUMPS := 6
## Slower than this it only falls.
const SPENT := 13.0
## Cosine to the surface: flatter than this it jumps off stone too.
const FLAT := 0.32
const MASS := 1.4
const LIES := 30.0
const FAR := 170.0
## Metres of torn air behind it.
const WAKE := 2.4
## So many stay where they got stuck.
const MOST := 16
const STUCK := &"stuck_discs"

## What the blade is square to.
var up := Vector3.UP

var _edge := EDGE
var _jumps := 0
var _flown := 0.05
var _rider := {}
var _home := Transform3D.IDENTITY
var _quiver := 0.0
var _rest := Transform3D.IDENTITY

@onready var _blade: Node3D = $Model
@onready var _blur: Node3D = $Blur
@onready var _streak: Node3D = $Streak


func _ready() -> void:
	set_process(false)


func _face() -> void:
	var way := velocity.normalized()
	var side := way.cross(up)
	if side.length() > 0.05:
		up = side.cross(way).normalized()
		global_basis = Basis(side.normalized(), up, -way).orthonormalized()


func _physics_process(delta: float) -> void:
	_blade.rotate_y(-SPIN * delta)
	_flown = minf(_flown + velocity.length() * delta, WAKE)
	_streak.scale.z = _flown
	_shave(delta)
	var left := delta
	for meeting in MEETINGS:
		var before := global_position
		var speed := velocity.length()
		var hit := _advance(left)
		if hit.is_empty():
			break
		left = maxf(left - before.distance_to(hit.position) / maxf(speed, 1.0), 0.0)
		hit.way = velocity.normalized()
		if not _meet(hit):
			return
	if global_position.length() > FAR:
		queue_free()


## The rim takes along what stands beside the way of the middle.
func _shave(delta: float) -> void:
	var space := get_world_3d().direct_space_state
	var side := global_basis.x * SIDE
	for from: Vector3 in [global_position + side, global_position - side]:
		var query := PhysicsRayQueryParameters3D.create(
			from, from + velocity * delta, MASK, _passed
		)
		var hit := space.intersect_ray(query)
		if hit.is_empty() or hit.collider:
			continue
		var material := demolition.material_at(hit)
		if material and material.chip == &"splinter" and _edge > 0.0:
			hit.way = velocity.normalized()
			_slice(hit, _rub(hit))
			if not hit.held:  # or else the middle must meet it too, if it is wide enough
				_passed.append(hit.rid)


## Returns false when its flight is over.
func _meet(hit: Dictionary) -> bool:
	var material := demolition.material_at(hit)
	if material == null:
		if demolition.dent(hit, DENT * 2.0):  # a barrel
			return _jump(hit, null, 0.6)
		return _meet_ground(hit)
	if material.chip == &"splinter":
		return _cut(hit, material)
	if material.chip == &"glass" or material.hit_sound == &"slate_hit":
		demolition.strike(hit, hit.way, SMASH, 0.3, 2.0)
		return _go_on(hit, 0.95 if material.chip == &"glass" else 0.8)
	if material.chip == &"spark":
		demolition.strike(hit, hit.way, DENT, 0.25, 1.5, true)
		return _jump(hit, material, 0.72)
	if absf(hit.way.dot(hit.normal)) < FLAT:
		demolition.strike(hit, hit.way, DENT, 0.2, 1.0)
		return _jump(hit, material, 0.6)
	return _stick(hit, STAB)


func _meet_ground(hit: Dictionary) -> bool:
	var soil: DestructMaterial = load("res://materials/destruct/brick.tres")
	demolition.fx.hit(soil, hit.position, hit.normal, 260.0)
	if absf(hit.way.dot(hit.normal)) < FLAT:
		return _jump(hit, soil, 0.55)
	return _stick(hit, 0.0)


func _cut(hit: Dictionary, material: DestructMaterial) -> bool:
	var fx := demolition.fx
	var back: Vector3 = (hit.normal + up * randf_range(-0.5, 0.5)) * 2.6
	fx.grind(material, hit.position, back, 9)
	fx.grind(material, hit.position + hit.way * 0.1, hit.way * 3.4, 6)
	fx.sounds.play("disc_cut", hit.position, 1.1)
	var rubs := _rub(hit)
	_slice(hit, rubs)
	if _edge <= 0.0 or hit.held:  # too thick for one: it stays in the notch, the next one goes on
		return _stick(hit, 0.0)
	return _go_on(hit, lerpf(0.99, 0.93, rubs / RUBS.y))


func _slice(hit: Dictionary, rubs: float) -> void:
	_edge = maxf(demolition.slice(hit, up, _edge) - rubs, 0.0) if _edge > 0.0 else 0.0
	_passed.append_array(hit.get("made", []))


func _rub(hit: Dictionary) -> float:
	var spot := demolition.ride(hit)
	if spot.is_empty():
		return RUBS.x
	return clampf((spot.structure as Structure).graph.mass[spot.shard] * RUB, RUBS.x, RUBS.y)


func _go_on(hit: Dictionary, keep: float) -> bool:
	_passed.append(hit.rid)
	velocity *= keep
	global_position = hit.position
	if velocity.length() < SPENT:
		_drop()
		return false
	return true


func _jump(hit: Dictionary, material: DestructMaterial, keep: float) -> bool:
	_jumps += 1
	_flown = 0.05
	_passed.clear()
	var fx := demolition.fx
	if material == null or material.chip == &"spark":
		fx.ricochet(hit.position, hit.way.bounce(hit.normal))
		fx.sounds.play("disc_bounce", hit.position, 1.3)
	velocity = velocity.bounce(hit.normal) * keep
	velocity += Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)) * velocity.length() * 0.07
	up = (up + Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)) * 0.22).normalized()
	global_position = hit.position + hit.normal * 0.04
	_face()
	if _jumps > JUMPS or velocity.length() < SPENT:
		_drop()
		return false
	return true


## Half of it goes in, and it trembles for a moment.
func _stick(hit: Dictionary, blow: float) -> bool:
	set_physics_process(false)
	_blur.visible = false
	_streak.visible = false
	var rider := demolition.ride(hit)
	if blow > 0.0:  # stone turns it a little as it bites
		demolition.strike(hit, hit.way, blow, 0.22, 1.0)
		up = up.rotated(hit.way, randf_range(-0.5, 0.5))
	demolition.fx.sounds.play("disc_stick", hit.position, 1.3)
	_face()
	global_position = hit.position - hit.way * RADIUS * 0.3
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_rider = rider
	_rest = global_transform
	if rider:
		var now: Variant = demolition.ride_transform(rider)
		_home = ((now if now != null else Transform3D.IDENTITY) as Transform3D).affine_inverse()
		_home *= _rest
	_quiver = 1.0
	set_process(true)
	add_to_group(STUCK)
	var stuck := get_tree().get_nodes_in_group(STUCK)
	if stuck.size() > MOST:
		stuck[0].remove_from_group(STUCK)
		stuck[0].queue_free()
	return false


func _process(delta: float) -> void:
	if _rider:
		var now: Variant = demolition.ride_transform(_rider)
		if now == null:  # what held it is gone
			velocity = Vector3.ZERO
			_drop()
			return
		_rest = (now as Transform3D) * _home
	elif _quiver <= 0.0:
		set_process(false)
	_quiver = maxf(_quiver - delta * 1.6, 0.0)
	var shake := sin(_quiver * 95.0) * 0.16 * _quiver * _quiver
	var edge := _rest.origin + _rest.basis * Vector3(0, 0, -RADIUS * 0.7)
	var turn := Basis(_rest.basis.x, shake)
	global_transform = Transform3D(turn * _rest.basis, edge + turn * (_rest.origin - edge))


## Out of breath: a piece of steel that falls and lies.
func _drop() -> void:
	set_physics_process(false)
	set_process(false)
	remove_from_group(STUCK)
	var body := RigidBody3D.new()
	body.mass = MASS
	body.collision_layer = Demolition.SMALL_LAYER
	body.collision_mask = 1 | Structure.LAYER | Demolition.BIG_LAYER
	body.angular_damp = 0.8
	var shape := CollisionShape3D.new()
	var plate := CylinderShape3D.new()
	plate.radius = RADIUS
	plate.height = 0.02
	shape.shape = plate
	body.add_child(shape)
	body.add_to_group(Demolition.RUBBLE)
	demolition.add_child(body)
	body.global_transform = Transform3D(global_basis.orthonormalized(), global_position)
	body.linear_velocity = velocity.limit_length(7.0)
	body.angular_velocity = up * -12.0 + global_basis.x * randf_range(-3, 3)
	body.reset_physics_interpolation()
	_blur.queue_free()
	_blade.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_INHERIT
	_blade.reparent(body, false)
	get_tree().create_timer(LIES, false, true).timeout.connect(body.queue_free)
	queue_free()
