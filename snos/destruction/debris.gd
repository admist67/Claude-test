class_name Debris
extends RefCounted
## Shards that fly together as one body.

const MOST_SPIN := 9.0
## How many times taller than wide a piece must be to go over, and how fast it starts, radians a second.
const SLENDER := 1.7
const TIPPING := 0.42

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
var before := Transform3D.IDENTITY
var now := Transform3D.IDENTITY
var velocity := Vector3.ZERO
## What it started with.
var kick := Vector3.ZERO
var spin := Vector3.ZERO
var awake := true
## Lies still and costs nothing until something wakes it.
var frozen := false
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
var weighed_at := 0.0
## Shards it stood on when it was weighed last.
var feet := PackedInt32Array()
## Box round the points it rests on.
var footprint := AABB()
## Squares of the map where the frozen piece is listed, see Demolition._lying.
var squares := Rect2i()


## Shards that have just come loose, with the push they got. `parent` is the piece they broke off.
static func gather(
	from: Structure, loose: PackedInt32Array, parent: Debris, turning: Vector3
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
	debris.spin = turning + twist / (debris.mass * maxf(debris.reach * debris.reach * 0.35, 0.01))
	if parent == null and debris.kick.length_squared() > 1.0:
		var wild := Vector3(randfn(0.0, 1.0), randfn(0.0, 1.0), randfn(0.0, 1.0))
		debris.spin += wild * minf(debris.kick.length() * 0.12 / maxf(debris.reach, 0.1), 5.0)
	if parent == null and size.size.y > SLENDER * maxf(size.size.x, size.size.z):
		debris.spin += debris._tip()
	debris.spin = debris.spin.limit_length(MOST_SPIN)
	debris.velocity = debris.kick
	debris.now = Transform3D(Basis.IDENTITY, middle)
	if parent:
		var frame := parent.now * Transform3D(Basis.IDENTITY, -parent.origin)
		debris.now = Transform3D(frame.basis, frame * middle)
		debris.velocity += (
			parent.velocity + debris.spin.cross(debris.now.origin - parent.now.origin)
		)
		# A chunk that broke off a flying one was braked together with it.
		debris.crushed_at = parent.crushed_at
	debris.before = debris.now
	debris.rest = debris.now.origin
	debris.moved_off = parent == null
	debris.footprint = AABB(debris.rest, Vector3.ZERO)
	return debris


## A tower or a tree does not sit down on its stump: it goes over, towards the side it was cut from.
func _tip() -> Vector3:
	var way := Vector3(-kick.x, 0, -kick.z)
	if way.length_squared() < 1e-6:
		way = Vector3(randfn(0.0, 1.0), 0, randfn(0.0, 1.0))
	return Vector3.UP.cross(way.normalized()) * TIPPING


## Where a point of the untouched building is now.
func carry(point: Vector3) -> Vector3:
	return now * (point - origin)
