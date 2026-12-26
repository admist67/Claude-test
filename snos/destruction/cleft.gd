class_name Cleft
extends RefCounted
## What a maul makes of a board, a post or a trunk: halves as long as it was. No mesh is made for
## that. The canvas has the same wood several times over: as its shards, as the pieces these would
## break into, as one whole element. Every half is drawn with another of them, and the shader draws
## what lies beyond the split back to it, as it does for the ends of a cut board, see Boards.

## Metres: what would come out thinner than this is split the other way, and a stick is not split.
const THIN := 0.045
const STICK := 0.05
## The split runs no nearer to a side than this share of the width.
const LEAST := 0.3
## From this width on a sliver comes out of the middle, that share of it, if it is not too long.
const THICK := 0.12
const SLIVER := 0.2
const LONGEST_SLIVER := 4.5
## So many times longer than wide it has a grain that shows; what is shorter stands on its end.
const LONG := 1.6
## Share of the wood that must have pieces if a half is to be drawn with them.
const ENOUGH := 0.6
## A half goes on over a gap of so many metres.
const GAP := 0.08
## Sine of the angle to the grain below which a blow counts as coming from the end.
const ENDWISE := 0.35
## A trunk is so many times higher than wide, a limb is not.
const UPRIGHT := 3.0
const NOWHERE := 1000.0
const SHEET := 0.006

var _shapes: Array[RID] = []


class Halves:
	extends RefCounted
	## A building of nothing but these halves, at home where the wood was.
	var structure: Structure
	var parts: Array[PackedInt32Array] = []
	## Square to the split, in the space of the building: the first part lies on the low side of it.
	var across := Vector3.RIGHT


## Once the bodies are gone.
func clear() -> void:
	for shape in _shapes:
		PhysicsServer3D.free_rid(shape)
	_shapes.clear()


static func is_tree(plan: Blueprint) -> bool:
	return plan.surfaces.any(
		func(surface: Dictionary) -> bool: return surface.surface.begins_with("leaves")
	)


## All of the same wood that still holds together with this shard: of a tree the trunk, which was
## built of several lengths. Empty for a limb with its leaves and for what is no wood at all.
static func run_of(structure: Structure, start: int) -> PackedInt32Array:
	var plan := structure.blueprint
	var graph := structure.graph
	var run := PackedInt32Array()
	var tree := is_tree(plan)
	if structure.material_of(start).chip != &"splinter" or structure.idents:
		return run
	if tree and not _is_trunk(plan, plan.element[start]):
		return run
	run.append(start)
	var at := 0
	while at < run.size():
		var shard := run[at]
		at += 1
		for link in range(graph.first[shard], graph.first[shard + 1]):
			var other := graph.links[link]
			if (
				graph.bond_health[graph.link_bonds[link]] > 0.0
				and structure.group[other] == structure.group[start]
				and not run.has(other)
				and (
					plan.element[other] == plan.element[shard]
					or tree and _is_trunk(plan, plan.element[other])
				)
			):
				run.append(other)
	return run


static func _is_trunk(plan: Blueprint, element: int) -> bool:
	var points := PackedVector3Array()
	for shard in range(plan.element_first[element], plan.element_first[element + 1]):
		points.append_array(_corners(plan, shard))
	var box := _box(points)
	return box.size.y > UPRIGHT * maxf(box.size.x, box.size.z)


## Which way the grain of a run goes in the building's own space, and how long it is that way.
static func grain_of(structure: Structure, run: PackedInt32Array) -> Vector3:
	var points := _all_corners(structure.blueprint, run)
	var box := _box(points)
	var long := box.get_longest_axis_index()
	if box.size[long] < LONG * maxf(box.size[(long + 1) % 3], box.size[(long + 2) % 3]):
		return Vector3.UP * box.size.y
	var ends := [Vector3.ZERO, Vector3.ZERO]
	var count := [0, 0]
	for point in points:
		var part := inverse_lerp(box.position[long], box.end[long], point[long])
		if part < 0.2 or part > 0.8:
			ends[int(part > 0.5)] += point
			count[int(part > 0.5)] += 1
	var axis: Vector3 = (ends[1] / count[1] - ends[0] / count[0]).normalized()
	var span := _span(points, axis)
	return axis * (span.y - span.x)


## Splits a run where a blow met it. `way` is how the blow went and `side` what it does if it came
## from the end; all in the building's own space. `whole` is the number of a mesh of all of it in the
## canvas, or -1. Returns null if there is no second copy of this wood, or if it is a mere stick.
func split(
	structure: Structure,
	run: PackedInt32Array,
	whole: int,
	point: Vector3,
	way: Vector3,
	side: Vector3
) -> Halves:
	var grain := grain_of(structure, run)
	var axis := grain.normalized()
	var points := _all_corners(structure.blueprint, run)
	var across := _across(points, axis, way, side)
	var span := _span(points, across)
	var wide := span.y - span.x
	if wide < STICK:
		return null
	var with_pieces := has_pieces(structure, run)
	if not with_pieces and whole < 0:
		return null
	var at := clampf(point.dot(across), span.x + wide * LEAST, span.y - wide * LEAST)
	var low := Vector2(-NOWHERE, at)
	var high := Vector2(at, NOWHERE)
	var halves := Halves.new()
	halves.across = across
	var made := Maker.new(structure, across)
	if with_pieces and whole >= 0 and wide > THICK and grain.length() < LONGEST_SLIVER:
		low.y -= wide * SLIVER * 0.5
		high.x += wide * SLIVER * 0.5
	for shard in run:
		made.add(structure.blueprint, shard, structure.shard_ident + shard, low)
	halves.parts.append_array(made.chain(axis))
	if with_pieces:
		var pieces := structure.pieces()
		var first := structure.blueprint.parts_first
		for shard in run:
			for piece in range(first[shard], first[shard + 1]):
				made.add(pieces.blueprint, piece, pieces.shard_ident + piece, high)
		halves.parts.append_array(made.chain(axis))
	if whole >= 0:
		if with_pieces and low.y < high.x:
			high = Vector2(low.y, high.x)
		if not with_pieces or high.y < NOWHERE:
			made.add_whole(run, whole, high)
			halves.parts.append_array(made.chain(axis))
	halves.structure = made.finish()
	_shapes.append_array(made.plan.shapes)
	return halves


## Square to the split: it holds the grain and the way of the blow, but makes no sheets.
static func _across(
	points: PackedVector3Array, axis: Vector3, way: Vector3, side: Vector3
) -> Vector3:
	var across := axis.cross(way)
	if across.length() < ENDWISE:
		across = side - axis * side.dot(axis)
		if across.length() < ENDWISE:
			across = axis.cross(Vector3.UP if absf(axis.y) < 0.7 else Vector3.RIGHT)
	across = across.normalized()
	var span := _span(points, across)
	if span.y - span.x < THIN * 2.0:
		var other := axis.cross(across)
		var wide := _span(points, other)
		if wide.y - wide.x > span.y - span.x:
			across = other
	return -across if across.y < 0.0 else across


## Whether most of the wood has pieces cut for it beforehand.
static func has_pieces(structure: Structure, run: PackedInt32Array) -> bool:
	var plan := structure.blueprint
	if plan.parts_first.is_empty():
		return false
	var all := 0.0
	var cut := 0.0
	for shard in run:
		all += plan.volume[shard]
		if plan.parts_first[shard + 1] > plan.parts_first[shard]:
			cut += plan.volume[shard]
	return cut > all * ENOUGH


## Whether this run is all of one element.
static func is_whole(structure: Structure, run: PackedInt32Array) -> bool:
	var plan := structure.blueprint
	if plan.element_first.is_empty():  # a splinter
		return false
	var element := plan.element[run[0]]
	for shard in run:
		if plan.element[shard] != element:
			return false
	return run.size() == plan.element_first[element + 1] - plan.element_first[element]


static func _all_corners(plan: Blueprint, run: PackedInt32Array) -> PackedVector3Array:
	var points := PackedVector3Array()
	for shard in run:
		points.append_array(_corners(plan, shard))
	return points


static func _corners(plan: Blueprint, shard: int) -> PackedVector3Array:
	var corners := plan.hull.slice(plan.hull_first[shard], plan.hull_first[shard + 1])
	for i in corners.size():
		corners[i] += plan.center[shard]
	return corners


static func _box(points: PackedVector3Array) -> AABB:
	var box := AABB(points[0], Vector3.ZERO)
	for point in points:
		box = box.expand(point)
	return box


static func _span(points: PackedVector3Array, axis: Vector3) -> Vector2:
	var span := Vector2(INF, -INF)
	for point in points:
		var along := point.dot(axis)
		span = Vector2(minf(span.x, along), maxf(span.y, along))
	return span


## Puts the halves together, one shard after another.
class Maker:
	extends RefCounted
	var plan := Blueprint.new()
	var _from: Structure
	var _across: Vector3
	var _idents := PackedInt32Array()
	var _trims := PackedVector4Array()
	## The first shard of the part that is being made.
	var _start := 0

	func _init(from: Structure, across: Vector3) -> void:
		_from = from
		_across = across
		plan.name = from.blueprint.name
		plan.loose = true
		plan.element_count = from.blueprint.element_count
		plan.element_cluster = from.blueprint.element_cluster
		plan.hull_first.append(0)

	## What of this shard lies within `span`, drawn with the mesh number `ident`.
	func add(source: Blueprint, shard: int, ident: int, span: Vector2) -> void:
		var corners := Cleft._corners(source, shard)
		_add(corners, source.volume[shard], source.fill[shard], ident, span)
		if plan.element.size() < plan.shard_count:
			plan.element.append(source.element[shard])
			plan.material.append(source.material[shard])

	## The same for a run that is drawn with the mesh of its whole element.
	func add_whole(run: PackedInt32Array, ident: int, span: Vector2) -> void:
		var source := _from.blueprint
		var volume := 0.0
		for shard in run:
			volume += source.volume[shard]
		var corners := Cleft._all_corners(source, run)
		_add(corners, volume, source.fill[run[0]], ident, span)
		if plan.element.size() < plan.shard_count:
			plan.element.append(source.element[run[0]])
			plan.material.append(source.material[run[0]])

	func _add(
		corners: PackedVector3Array, volume: float, fill: float, ident: int, span: Vector2
	) -> void:
		var own := Cleft._span(corners, _across)
		var kept := Vector2(maxf(own.x, span.x), minf(own.y, span.y))
		if kept.y - kept.x < SHEET:  # lies on the other side
			return
		var middle := Vector3.ZERO
		for i in corners.size():
			var along := corners[i].dot(_across)
			corners[i] += _across * (clampf(along, kept.x, kept.y) - along)
			middle += corners[i] / corners.size()
		var reach := 0.0
		for corner in corners:
			plan.hull.append(corner - middle)
			reach = maxf(reach, corner.distance_to(middle))
		plan.hull_first.append(plan.hull.size())
		plan.center.append(middle)
		plan.volume.append(volume * (kept.y - kept.x) / (own.y - own.x))
		plan.fill.append(fill)
		plan.radius.append(reach)
		plan.anchored.append(0)
		plan.shapes.append(RID())
		plan.need_shape(plan.shard_count)
		plan.shard_count += 1
		_idents.append(ident)
		_trims.append(Vector4(_across.x, _across.z, span.x, span.y))

	## Joins what was added since the last time, end to end. Where there is a gap a new part begins.
	func chain(axis: Vector3) -> Array[PackedInt32Array]:
		var spans: Dictionary[int, Vector2] = {}
		for shard in range(_start, plan.shard_count):
			spans[shard] = Cleft._span(Cleft._corners(plan, shard), axis)
		_start = plan.shard_count
		var order := spans.keys()
		order.sort_custom(func(a: int, b: int) -> bool: return spans[a].x < spans[b].x)
		var parts: Array[PackedInt32Array] = []
		var last := -1
		for shard: int in order:
			if last < 0 or spans[shard].x > spans[last].y + GAP:
				parts.append(PackedInt32Array())
			else:
				_join(last, shard, spans[last].y - spans[last].x)
			parts[-1].append(shard)
			last = shard
		return parts

	func _join(a: int, b: int, long: float) -> void:
		plan.bond_a.append(a)
		plan.bond_b.append(b)
		plan.bond_area.append(plan.volume[a] / maxf(long, 0.05))
		plan.bond_joint.append(1.0)
		plan.bond_middle.append((plan.center[a] + plan.center[b]) * 0.5)

	func finish() -> Structure:
		var made := Structure.new(plan, _from.place, RID(), true)
		made.group.fill(-1)
		made.index = _from.index
		made.total_mass = _from.total_mass
		made.middle = _from.middle
		made.element_whole.resize(plan.element_count)
		made.idents = _idents
		made.trims = _trims
		made.bond_middle = made.place * plan.bond_middle
		var graph := made.graph
		graph.mass = plan.masses()
		graph.center = made.center
		graph.bond_middle = made.bond_middle
		graph.anchored = plan.anchored
		graph.bond_a = plan.bond_a
		graph.bond_b = plan.bond_b
		var holds := PackedFloat32Array()
		var costs := PackedInt32Array()
		for bond in plan.bond_a.size():
			var area := plan.bond_area[bond]
			var material := made.material_of(plan.bond_a[bond])
			graph.bond_width.append(sqrt(area))
			holds.append(material.shear * area * 1000.0 / Structure.GRAVITY)
			costs.append(1)
		graph.setup(holds, holds, costs, costs)
		return made
