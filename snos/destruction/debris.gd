class_name Debris
extends RefCounted
## Shards that fly together as one body.

const MOST_SPIN := 9.0
const SHAPES := 180
const AIR := 0.04
const AIR_SPIN := 0.35
## Seconds of touching after which a piece counts as lying in the heap.
const GRATES := 0.35
## Metres from the middle to the farthest corner.
const TOPPLES := 0.8
const CANDLE := 2.0
## Radians per second.
const NUDGE := 0.09
const NUDGES := 3
const SLIPS := 3
const CONTACTS := 4
## How many times taller than wide a piece must be to go over, and how fast it starts, radians a second.
const SLENDER := 1.7
const TIPPING := 0.42
## The arms of a crane do not count for more than so many metres of width.
const MAST := 3.0
## A factory chimney: from this height on it turns about its foot, slowly at first, and does not
## find its balance on the rubble under it before it leans that much, radians. A tower on legs
## does the same from the second height on.
const STACK := 13.0
const ON_LEGS := 6.0
const STACK_TIPPING := 0.16
const LEANS := 0.2
## So far its own stump cannot hold it, wherever its foot catches on the way.
const GONE := 1.2
## Metres per second: a whole tower that got less than this does not mind the push.
const FEEBLE := 0.2

var id := 0
var body: RID
## Row of this body in the canvas, where its shards read their place from.
var slot := 0
var structure: Structure
var shards: PackedInt32Array
## Shard behind each collision shape.
var shape_shards: PackedInt32Array
var origin := Vector3.ZERO
var mass := 0.0
var volume := 0.0
var now := Transform3D.IDENTITY
var velocity := Vector3.ZERO
## What it started with.
var kick := Vector3.ZERO
var spin := Vector3.ZERO
## 1 when a lone shard has taken enough blows to break once more, see Splinters.
var worn := 0.0
var waits := false
var awake := true
## Has its place in the canvas since this very tick.
var fresh := true
## Lies still and costs nothing until something wakes it.
var frozen := false
## The end of a cut board hangs on by these shards of its building; -1 is the ground. See Boards.
var nails := PackedInt32Array()
var nailed_to: Structure
## Where it lay, and whether it has moved off since it woke.
var rest := Vector3.ZERO
var moved_off := true
var age := 0.0
## How long it has been lying almost still.
var calm := 0.0
## No part of it is farther than this from its middle.
var reach := 0.0
var crushed_at := -1.0
## Seconds it goes on trailing dust after a blast.
var smoking := 0.0
## Its weight on standing shards: (building, shard) -> kilograms.
var resting: Dictionary[Vector2i, float] = {}
var woken_at := -1.0
var weighed_at := 0.0
## Shards it stood on when it was weighed last.
var feet := PackedInt32Array()
## Pieces it touches, and those that came to rest on it: they wake when it moves away.
var under: Dictionary[RID, bool] = {}
var holds: Dictionary[int, bool] = {}
## Where it was when the first of them lay down.
var held_at := Vector3.ZERO
var touches := 0
var nudges := 0
## Touches what still stands.
var on_building := false
## Box round the points it rests on.
var footprint := AABB()
## Squares of the map where the frozen piece is listed, see Demolition._lying.
var squares := Rect2i()
## Something else than its own stump holds it.
var propped := false

## The axis a chimney turns about while it starts to go over.
var _over := Vector3.ZERO
var _height := 0.0
var _touching := 0.0
var _grating := false


## Shards that have just come loose, with the push they got. `parent` is the piece they broke off,
## `turn` its spin; without a parent it is the side the building was cut from when they let go.
static func gather(
	from: Structure, loose: PackedInt32Array, parent: Debris, turn: Vector3
) -> Debris:
	var debris := Debris.new()
	var graph := from.graph
	var middle := Vector3.ZERO
	debris.structure = from
	debris.shards = loose
	for shard in loose:
		var m := graph.mass[shard]
		debris.mass += m
		debris.volume += from.blueprint.volume[shard]
		middle += from.center[shard] * m
		debris.kick += from.kicks.get(shard, Vector3.ZERO) * m
	middle /= debris.mass
	debris.kick /= debris.mass
	debris.origin = middle
	var twist := Vector3.ZERO
	var size := AABB(middle, Vector3.ZERO)
	for shard in loose:
		var arm := from.center[shard] - middle
		size = size.expand(from.center[shard])
		debris.reach = maxf(debris.reach, arm.length() + from.blueprint.radius[shard])
		if from.kicks.has(shard):
			twist += arm.cross(from.kicks[shard]) * graph.mass[shard]
			from.kicks.erase(shard)
	# A push that is stronger on one side turns the piece; a lone shard tumbles as it was hit.
	debris.spin = (
		(turn if parent else Vector3.ZERO)
		+ twist / (debris.mass * maxf(debris.reach * debris.reach * 0.35, 0.01))
	)
	if parent == null and debris.kick.length_squared() > 1.0:
		var wild := Vector3(randfn(0.0, 1.0), randfn(0.0, 1.0), randfn(0.0, 1.0))
		debris.spin += wild * minf(debris.kick.length() * 0.12 / maxf(debris.reach, 0.1), 5.0)
	debris.velocity = debris.kick
	debris._height = size.size.y
	var wide := maxf(size.size.x, size.size.z)
	if from.blueprint.mast:
		wide = minf(wide, MAST)
	if parent == null and size.size.y > SLENDER * wide:
		debris._tip(turn)
	elif parent and debris._is_high():
		debris._over = parent._over
	debris.spin = debris.spin.limit_length(MOST_SPIN)
	debris.now = Transform3D(Basis.IDENTITY, middle)
	if parent:
		var frame := parent.now * Transform3D(Basis.IDENTITY, -parent.origin)
		debris.now = Transform3D(frame.basis, frame * middle)
		debris.velocity += (
			parent.velocity + debris.spin.cross(debris.now.origin - parent.now.origin)
		)
		# A chunk that broke off a flying one was braked together with it.
		debris.crushed_at = parent.crushed_at
	debris.rest = debris.now.origin
	debris.moved_off = parent == null
	debris.footprint = AABB(debris.rest, Vector3.ZERO)
	return debris


## A tower or a tree does not sit down on its stump: it goes over, towards the side it was cut from.
func _tip(side: Vector3) -> void:
	var way := Vector3(-kick.x, 0, -kick.z)
	if structure.notch.is_there() or way.length() < FEEBLE * mass / structure.total_mass:
		way = side * Vector3(1, 0, 1)
	if way.length_squared() < 1e-6:
		way = Vector3(randfn(0.0, 1.0), 0, randfn(0.0, 1.0))
	var over := Vector3.UP.cross(way.normalized())
	if _is_high():
		_over = over
	else:
		spin += over * TIPPING


func _is_high() -> bool:
	return _height > (ON_LEGS if structure.blueprint.tower else STACK)


## Something else guides it from now on.
func let_fall() -> void:
	_over = Vector3.ZERO


## Turned about its middle a chimney would kick its own stump away and sit down on the spot. Once it
## leans enough it falls by itself, unless its foot is caught in the stump.
func _go_over() -> void:
	var lean := now.basis.y.angle_to(Vector3.UP)
	if lean > (LEANS if propped else GONE):
		_over = Vector3.ZERO
		return
	var turning := _over * (STACK_TIPPING + minf(lean, LEANS))
	var speed := turning.cross(Vector3.UP * _height * 0.5) + Vector3.UP * velocity.y
	if lean > LEANS:
		var turns: Vector3 = PhysicsServer3D.body_get_state(
			body, PhysicsServer3D.BODY_STATE_ANGULAR_VELOCITY
		)
		if turns.dot(_over) > STACK_TIPPING:
			return
		speed = turning.cross(now.basis.y * _height * 0.5)
	PhysicsServer3D.body_set_state(body, PhysicsServer3D.BODY_STATE_ANGULAR_VELOCITY, turning)
	PhysicsServer3D.body_set_state(body, PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY, speed)


## Gives it a body of its own in the physics world; `moved` hears of it every tick while it moves.
func make_body(space: RID, material: DestructMaterial, moved: Callable) -> void:
	var small := volume < Demolition.SMALL_VOLUME
	body = PhysicsServer3D.body_create()
	PhysicsServer3D.body_set_mode(body, PhysicsServer3D.BODY_MODE_RIGID)
	var step := ceili(shards.size() / float(SHAPES))
	for i in range(0, shards.size(), step):
		var shard := shards[i]
		var at := Transform3D(structure.place.basis, structure.center[shard] - origin)
		PhysicsServer3D.body_add_shape(body, structure.shapes[shard], at)
		shape_shards.append(shard)
	PhysicsServer3D.body_set_param(body, PhysicsServer3D.BODY_PARAM_MASS, mass)
	PhysicsServer3D.body_set_param(body, PhysicsServer3D.BODY_PARAM_FRICTION, material.friction)
	PhysicsServer3D.body_set_param(body, PhysicsServer3D.BODY_PARAM_BOUNCE, material.bounce)
	PhysicsServer3D.body_set_param(body, PhysicsServer3D.BODY_PARAM_LINEAR_DAMP, AIR)
	PhysicsServer3D.body_set_param(body, PhysicsServer3D.BODY_PARAM_ANGULAR_DAMP, AIR_SPIN)
	PhysicsServer3D.body_set_collision_layer(
		body, Demolition.SMALL_LAYER if small else Demolition.BIG_LAYER
	)
	var mask := Demolition.GROUND_LAYER | Structure.LAYER | Demolition.BIG_LAYER
	PhysicsServer3D.body_set_collision_mask(body, mask if small else mask | Demolition.PLAYER_LAYER)
	PhysicsServer3D.body_set_max_contacts_reported(
		body, CONTACTS if shards.size() < Demolition.CHUNK else CONTACTS * 4
	)
	PhysicsServer3D.body_set_state(body, PhysicsServer3D.BODY_STATE_TRANSFORM, now)
	PhysicsServer3D.body_set_space(body, space)
	PhysicsServer3D.body_set_state(body, PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY, velocity)
	PhysicsServer3D.body_set_state(body, PhysicsServer3D.BODY_STATE_ANGULAR_VELOCITY, spin)
	PhysicsServer3D.body_set_state_sync_callback(body, moved.bind(self))


## Whether one of its nails still sits in something that stands.
func is_nailed() -> bool:
	for shard in nails:
		if shard < 0 or nailed_to.graph.standing[shard]:
			return true
	return false


## Its middle is over what it touches, so it is not just about to fall over.
func balanced() -> bool:
	if touches == 0:
		return false
	if reach < TOPPLES:
		return true
	var foot := footprint.grow(0.03)
	return (
		now.origin.x > foot.position.x
		and now.origin.x < foot.end.x
		and now.origin.z > foot.position.z
		and now.origin.z < foot.end.z
	)


## Tall and upright on a narrow heap of rubble.
func is_candle() -> bool:
	if reach < CANDLE or under.is_empty() or on_building:
		return false
	var foot := maxf(minf(footprint.size.x, footprint.size.z), 0.1)
	return now.origin.y - footprint.end.y > foot * 2.0


## The rubble under a candle gives a little on the side to which it leans.
func loses_balance() -> bool:
	if nudges >= NUDGES or not is_candle():
		return false
	nudges += 1
	calm = 0.0
	var foot := footprint.get_center()
	var lean := (now.origin - foot) * Vector3(1, 0, 1)
	if lean.length_squared() < 0.0001:
		lean = Vector3.RIGHT
	var turning := Vector3.UP.cross(lean.normalized()) * NUDGE * nudges
	PhysicsServer3D.body_set_state(body, PhysicsServer3D.BODY_STATE_ANGULAR_VELOCITY, turning)
	PhysicsServer3D.body_set_state(
		body, PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY, turning.cross(now.origin - foot)
	)
	return true


func nearest_shard(point: Vector3) -> int:
	var home := now.affine_inverse() * point + origin
	var best := shards[0]
	for shard in shards:
		if (
			structure.center[shard].distance_squared_to(home)
			< structure.center[best].distance_squared_to(home)
		):
			best = shard
	return best


## A piece knocked out of a wall does not jam between its neighbours: it slides past those that are
## not straight in its way.
func slip_out(way: Vector3, most := SLIPS) -> void:
	if shards.size() > most:
		return
	var graph := structure.graph
	for shard in shards:
		for link in range(graph.first[shard], graph.first[shard + 1]):
			var other := graph.links[link]
			if structure.group[other] != 0:
				continue
			var there := structure.center[shard].direction_to(structure.center[other])
			if way.dot(there) < 0.6:
				PhysicsServer3D.body_add_collision_exception(body, structure.bodies[other])


## Another piece came to rest on this one.
func hold(id: int) -> void:
	if holds.is_empty():
		held_at = now.origin
	holds[id] = true


func stir() -> void:
	PhysicsServer3D.body_set_state(body, PhysicsServer3D.BODY_STATE_SLEEPING, false)


## Rubble that rolls and grates in a heap loses speed much faster than a piece in the air.
## Whatever is big enough to topple does so at its own pace.
func rub(touches: bool, step: float) -> void:
	if _over != Vector3.ZERO:
		_go_over()
	if reach > TOPPLES:
		return
	_touching = clampf(_touching + (step if touches else -step * 2.0), 0.0, GRATES)
	var heavy_going := _touching >= GRATES if not _grating else _touching > 0.0
	if heavy_going == _grating:
		return
	_grating = heavy_going
	PhysicsServer3D.body_set_param(
		body, PhysicsServer3D.BODY_PARAM_LINEAR_DAMP, 1.6 if _grating else AIR
	)
	PhysicsServer3D.body_set_param(
		body, PhysicsServer3D.BODY_PARAM_ANGULAR_DAMP, 3.5 if _grating else AIR_SPIN
	)


## How far it has flown, in the building's own space: its mesh still stands at the building's place.
func flight() -> Transform3D:
	return structure.place_back * now.translated_local(-origin) * structure.place


## Where a point of the untouched building is now.
func carry(point: Vector3) -> Vector3:
	return now * (point - origin)
