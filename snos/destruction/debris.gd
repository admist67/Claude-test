class_name Debris
extends RefCounted
## Shards that fly together as one body.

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


## Where a point of the untouched building is now.
func carry(point: Vector3) -> Vector3:
	return now * (point - origin)
