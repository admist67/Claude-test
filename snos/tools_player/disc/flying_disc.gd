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
## The blade feels its way along these lines, the middle first: they lie closer to each other than a
## lath is wide, or else one could stand between two of them and stay whole.
const LINES: Array[float] = [
	0.0, 0.025, -0.025, 0.05, -0.05, 0.075, -0.075, 0.1, -0.1, 0.125, -0.125
]
const BITES: Array[float] = [0.1, -0.1]
## A thick thing this near to the middle stops it, one farther out only gets a notch.
const NEAR := 0.03
## Cosine: a surface turned this much to the rim is met flat, a corner pushes towards the middle.
const FACING := 0.94
## Things it can go through in one tick; what is left waits for the next one.
const MEETINGS := 6
const JUMPS := 6
## Metres a second at which a blade that nobody leads has too little to go on.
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

## Slower than this it falls.
var _slowest := SPENT
var _edge := EDGE
## Has a notch at the side; only the middle of the blade can still meet it.
var _notched: Array[RID] = []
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
	velocity.y -= gravity * delta
	var left := delta
	for meeting in MEETINGS:
		var hit := _next(velocity * left)
		if hit.is_empty():
			global_position += velocity * left
			_face()
			break
		left = maxf(left - hit.far / maxf(velocity.length(), 1.0), 0.0)
		if not _meet(hit):
			return
	if global_position.length() > FAR:
		queue_free()


## What the round blade meets first, with any part of its rim. `hit.reach` tells how far that is from
## the middle, `hit.at` where the middle is by then. The ground and what lies on it count for the
## middle alone, a barrel does not.
func _next(way: Vector3) -> Dictionary:
	var ahead := way.normalized()
	var aside := global_basis.x
	var beside := _passed + _notched
	var next := {}
	var far := INF
	for reach in LINES:
		var depth := sqrt(RADIUS * RADIUS - reach * reach)
		var from := global_position + aside * reach
		var known := _passed if absf(reach) < NEAR else beside
		var hit := _feel(from, from + way + ahead * depth, known)
		if hit.is_empty() or (reach != 0.0 and hit.collider and not hit.collider is Thing):
			continue
		var run := maxf((hit.position - from).dot(ahead) - depth, 0.0)
		if run < far:
			far = run
			next = hit
			next.reach = reach
			var inward := -(aside * reach + ahead * depth) / RADIUS
			if reach != 0.0 and inward.dot(hit.normal) < FACING:  # a corner, a pipe
				next.normal = inward
	if next:
		next.way = ahead
		next.far = far
		next.at = global_position + ahead * far
	return next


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
	_slice(hit)
	var is_near := absf(hit.reach) < NEAR
	if hit.held and is_near and _edge > 0.0:
		_bite(hit)
	if _edge <= 0.0 or (hit.held and is_near):  # it stays in the notch, the next one goes on
		if demolition.ride(hit):
			return _stick(hit, 0.0)
		_drop()  # what took the last of its edge is off
		return false
	return _go_on(hit, lerpf(0.99, 0.93, rubs / RUBS.y), _notched if hit.held else _passed)


## The sides of the blade help where the middle alone cannot get through.
func _bite(hit: Dictionary) -> void:
	for reach in BITES:
		var from: Vector3 = hit.at + global_basis.x * reach
		var side := _feel(from, from + hit.way * RADIUS * 2.0, _passed)
		if side.is_empty() or side.collider or _edge <= 0.0:
			continue
		side.way = hit.way
		var material := demolition.material_at(side)
		if material and material.chip == &"splinter":
			_slice(side)
	if _edge > 0.0:
		_slice(hit)


func _slice(hit: Dictionary) -> void:
	var rubs := _rub(hit)
	_edge = maxf(demolition.slice(hit, up, _edge) - rubs, 0.0)
	_passed.append_array(hit.made)


func _feel(from: Vector3, to: Vector3, known: Array[RID]) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, to, MASK, known)
	return get_world_3d().direct_space_state.intersect_ray(query)


func _rub(hit: Dictionary) -> float:
	var spot := demolition.ride(hit)
	if spot.is_empty():
		return RUBS.x
	return clampf((spot.structure as Structure).graph.mass[spot.shard] * RUB, RUBS.x, RUBS.y)


func _go_on(hit: Dictionary, keep: float, among := _passed) -> bool:
	among.append(hit.rid)
	velocity *= keep
	global_position = hit.at
	if velocity.length() < _slowest:
		_drop()
		return false
	return true


func _jump(hit: Dictionary, material: DestructMaterial, keep: float) -> bool:
	_jumps += 1
	_flown = 0.05
	_passed.clear()
	_notched.clear()
	var fx := demolition.fx
	var normal := (hit.normal as Vector3).normalized()  # that of a corner is a little too short
	if material == null or material.chip == &"spark":
		fx.ricochet(hit.position, hit.way.bounce(normal))
		fx.sounds.play("disc_bounce", hit.position, 1.3)
	velocity = velocity.bounce(normal) * keep
	velocity += Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)) * velocity.length() * 0.07
	up = (up + Vector3(randfn(0, 1), randfn(0, 1), randfn(0, 1)) * 0.22).normalized()
	global_position = hit.at + normal * 0.04
	_face()
	if _jumps > JUMPS or velocity.length() < _slowest:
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
	global_position = hit.at + hit.way * RADIUS * 0.7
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
func _drop() -> RigidBody3D:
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
	return body
