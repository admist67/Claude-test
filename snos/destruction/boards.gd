class_name Boards
extends RefCounted
## What a blade makes of a board, a batten or a stick: two of them, cut exactly where it went
## through. No mesh is made for that. One end is drawn with the mesh of the shard, the other with
## that of the whole element the shard belongs to, and the shader leaves out what is beyond the cut.

## Square metres of the section of a whole element, and metres across, up to which one pass of a
## blade is enough.
const SECTION := 0.008
const WIDE := 0.34
## Metres: what is shorter is not cut but torn out, the shortest end, and what becomes sawdust.
const SHORT := 0.2
const LEAST := 0.06
const KERF := 0.008
## So near to the end of its element a shard ends where that does.
const SAME := 0.03
## Farther than any board reaches: there is no cut on that side.
const NOWHERE := 1000.0
## Cosine to its flat side: below this a blade comes at its edge.
const EDGEWAYS := 0.35
## All that is nailed to something is looked at once in so many ticks.
const TICKS := 8

## Ends that hang on by their nails.
var _held: Array[Debris] = []
var _turn := 0
var _known: Dictionary[Blueprint, Dictionary] = {}
var _shapes: Array[RID] = []


class Board:
	## Which way the grain runs in the building's own space, never down.
	var axis := Vector3.UP
	## Where the shard begins and ends along it, and where its whole element does.
	var own := Vector2.ZERO
	var whole := Vector2.ZERO
	var section := 0.0
	## Square to its flat side.
	var face := Vector3.RIGHT

	func at(point: Vector3) -> float:
		return clampf(point.dot(axis), own.x + LEAST, own.y - LEAST)


## Once the bodies are gone.
func clear() -> void:
	for shape in _shapes:
		PhysicsServer3D.free_rid(shape)
	_shapes.clear()
	_held.clear()
	_known.clear()


## What the shard is like if a blade goes through it in one pass, otherwise null.
func find(structure: Structure, shard: int) -> Board:
	var plan := structure.blueprint
	if not _known.has(plan):
		_known[plan] = {}
	var known := _known[plan]
	if not known.has(shard):
		known[shard] = _measure(plan, shard)
	return known[shard]


## A branch is no board: it has leaves.
func _measure(plan: Blueprint, shard: int) -> Board:
	if (
		plan.element_first.is_empty()
		or Blueprint.materials()[plan.material[shard]].chip != &"splinter"
		or plan.surfaces.any(_is_leafy)
	):
		return null
	var element := plan.element[shard]
	var points := PackedVector3Array()
	var volume := 0.0
	for part in range(plan.element_first[element], plan.element_first[element + 1]):
		points.append_array(_corners(plan, part))
		volume += plan.volume[part]
	var board := Board.new()
	board.axis = _axis(points)
	board.whole = _span(points, board.axis)
	if volume > SECTION * (board.whole.y - board.whole.x):  # a thin piece of a post is no board
		return null
	var corners := _corners(plan, shard)
	board.own = _span(corners, board.axis)
	var long := board.own.y - board.own.x
	board.section = plan.volume[shard] / maxf(long, 0.001)
	var wide := 0.0
	for corner in corners:
		var arm := corner - plan.center[shard]
		wide = maxf(wide, (arm - board.axis * arm.dot(board.axis)).length() * 2.0)
	if long <= SHORT or wide >= WIDE:
		return null
	board.face = _face(corners, plan.center[shard], board.axis)
	return board


func _is_leafy(surface: Dictionary) -> bool:
	return (surface.surface as String).begins_with("leaves")


func _corners(plan: Blueprint, shard: int) -> PackedVector3Array:
	var corners := plan.hull.slice(plan.hull_first[shard], plan.hull_first[shard + 1])
	for i in corners.size():
		corners[i] += plan.center[shard]
	return corners


## From the middle of one end to the middle of the other.
func _axis(points: PackedVector3Array) -> Vector3:
	var box := AABB(points[0], Vector3.ZERO)
	for point in points:
		box = box.expand(point)
	var about := box.get_longest_axis()
	var span := _span(points, about)
	var ends := [PackedVector3Array(), PackedVector3Array()]
	for point in points:
		var part := inverse_lerp(span.x, span.y, point.dot(about))
		if part < 0.2 or part > 0.8:
			ends[int(part > 0.5)].append(point)
	var axis := (_middle(ends[1]) - _middle(ends[0])).normalized()
	return -axis if axis.y < 0.0 else axis


func _middle(points: PackedVector3Array) -> Vector3:
	var sum := Vector3.ZERO
	for point in points:
		sum += point
	return sum / maxi(points.size(), 1)


func _span(points: PackedVector3Array, axis: Vector3) -> Vector2:
	var span := Vector2(INF, -INF)
	for point in points:
		var along := point.dot(axis)
		span = Vector2(minf(span.x, along), maxf(span.y, along))
	return span


## Seen along the grain the corners of a board lie far apart across its width, but not across this.
func _face(corners: PackedVector3Array, middle: Vector3, axis: Vector3) -> Vector3:
	var side := axis.cross(Vector3.RIGHT if absf(axis.x) < 0.7 else Vector3.BACK).normalized()
	var other := axis.cross(side)
	var spread := Vector2.ZERO
	var mixed := 0.0
	for corner in corners:
		var out := Vector2((corner - middle).dot(side), (corner - middle).dot(other))
		spread += out * out
		mixed += out.x * out.y
	var turn := 0.5 * atan2(2.0 * mixed, spread.x - spread.y)
	return other * cos(turn) - side * sin(turn)


## Makes the two ends of a board, as shards of structure.ends. The one that stays is drawn with the
## board's own mesh; `spare` is the number of a second one in the canvas, or -1. Returns the numbers
## of the end that stays and of the one that goes; the latter is -1 if nothing can show it.
func cut(structure: Structure, shard: int, at: float, upper_goes: bool, spare: int) -> Vector2i:
	var board := find(structure, shard)
	var ends := _ends_of(structure)
	var low := Vector2(-NOWHERE, at - KERF * 0.5)
	var high := Vector2(at + KERF * 0.5, NOWHERE)
	var own := structure.idents[shard] if structure.idents else structure.shard_ident + shard
	var first := _add(ends, structure, shard, low if upper_goes else high, own)
	if spare < 0:
		return Vector2i(first, -1)
	if board.own.x > board.whole.x + SAME:
		low.x = board.own.x
	if board.own.y < board.whole.y - SAME:
		high.y = board.own.y
	return Vector2i(first, _add(ends, structure, shard, high if upper_goes else low, spare))


## A building of nothing but ends, beside the one they come from.
func _ends_of(structure: Structure) -> Structure:
	if structure.idents:  # is cut once more
		return structure
	if structure.ends == null:
		var plan := Blueprint.new()
		plan.name = structure.blueprint.name
		plan.loose = true
		plan.element_count = structure.blueprint.element_count
		plan.element_cluster = structure.blueprint.element_cluster
		plan.hull_first.append(0)
		var ends := Structure.new(plan, structure.place, RID(), true)
		ends.index = structure.index
		ends.total_mass = structure.total_mass
		ends.middle = structure.middle
		ends.element_whole.resize(plan.element_count)
		structure.ends = ends
	return structure.ends


## What lies within `span` along the grain, drawn with the mesh number `ident`.
func _add(ends: Structure, from: Structure, shard: int, span: Vector2, ident: int) -> int:
	var source := from.blueprint
	var board := find(from, shard)
	var axis := board.axis
	if from.trims:
		span = Vector2(maxf(span.x, from.trims[shard].z), minf(span.y, from.trims[shard].w))
	var part := Vector2(maxf(span.x, board.own.x), minf(span.y, board.own.y))
	var corners := _corners(source, shard)
	for i in corners.size():
		var along := corners[i].dot(axis)
		corners[i] += axis * (clampf(along, part.x, part.y) - along)
	var plan := ends.blueprint
	var number := plan.shard_count
	var middle := _middle(corners)
	var reach := 0.0
	for corner in corners:
		plan.hull.append(corner - middle)
		reach = maxf(reach, corner.distance_to(middle))
	plan.hull_first.append(plan.hull.size())
	plan.shard_count += 1
	plan.center.append(middle)
	plan.volume.append(board.section * (part.y - part.x))
	plan.fill.append(source.fill[shard])
	plan.radius.append(reach)
	plan.material.append(source.material[shard])
	plan.element.append(source.element[shard])
	plan.shapes.append(RID())
	plan.need_shape(number)
	_shapes.append(plan.shapes[number])
	ends.center.append(ends.place * middle)
	ends.group.append(-1)
	ends.idents.append(ident)
	ends.trims.append(Vector4(axis.x, axis.z, span.x, span.y))
	var masses := ends.graph.mass
	masses.append(ends.material_of(number).density * plan.volume[number] * plan.fill[number])
	ends.graph.lie_loose(ends.center, masses)
	var left := Board.new()
	left.axis = axis
	left.section = board.section
	left.face = board.face
	left.own = part
	left.whole = part
	if not _known.has(plan):
		_known[plan] = {}
	_known[plan][number] = left if part.y - part.x > SHORT else null
	return number


## To which side of it a blade that comes along `way` throws the end of a board: over its flat side.
func push_of(structure: Structure, shard: int, debris: Debris, way: Vector3) -> Vector3:
	var face := structure.place.basis * find(structure, shard).face
	if debris:
		face = debris.now.basis * face
	var side := face.dot(way)
	if absf(side) < EDGEWAYS:
		side = randf() - 0.5
	return face * signf(side)


## This end stays where it is until its last nail has gone.
func hold(end: Debris) -> void:
	_held.append(end)


## Returns the ends whose last nail has gone.
func loose() -> Array[Debris]:
	var fallen: Array[Debris] = []
	for i in ceili(_held.size() / float(TICKS)):
		_turn = (_turn + 1) % _held.size()
		var end := _held[_turn]
		if end.is_nailed():
			continue
		if end.nails:  # nobody has touched it, but it hangs on nothing now
			fallen.append(end)
		_held[_turn] = _held[-1]
		_held.pop_back()
		if _held.is_empty():
			break
	return fallen
