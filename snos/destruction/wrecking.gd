class_name Wrecking
extends RefCounted
## What the modified hammer and breaker do to a building: a heavy blow, the split of a maul, the
## notch of an axe and the wedge that cracks a post from the inside.

## How fast the halves of split wood part, and how much of the blow they take along, metres a second.
const PARTS := 1.5
const GOES_ON := 1.1
## What a heavy blow cannot drive out whole it tries as a smaller piece, in such steps of metres.
const NARROWER := 0.12
const NARROWEST := 0.35
## Share of its joules that such a blow has for the piece itself.
const BREAKS_UP := 0.6
## A trunk shorter than this is a stump: it is split like any other log.
const STUMP := 1.5
## A wedge cracks a post, a beam or a log through all of it. Of what is wider than BROAD, walls and
## slabs, only what lies no farther than this round it comes out.
const BROAD := 1.2
const ROUND_WEDGE := 0.85
## So many of the joints inside a cracked piece hold on.
const HOLDS_ON := 0.12
## Metres a second at which the lumps part, and joules for a lump that has no joints.
const BURSTS := 1.7
const CRACKS := 160000.0
const FELT := 2.5

var _site: Worksite
var _cleft := Cleft.new()


func _init(site: Worksite) -> void:
	_site = site


func clear() -> void:
	_cleft.clear()


## Whether that is a tree, standing or felled.
func is_tree(hit: Dictionary) -> bool:
	var spot := _site.ride(hit)
	return not spot.is_empty() and Cleft.is_tree((spot.structure as Structure).blueprint)


## A heavy blow drives the widest piece out of a wall that its joules are enough for, no farther than
## `reach` round the point. What is left of them breaks that piece up.
func breach(hit: Dictionary, energy: float, reach: float, push: float) -> void:
	var spot := _site.ride(hit)
	var stands: bool = not spot.is_empty() and spot.structure.group[spot.shard] == 0
	if not stands or spot.structure.blueprint.loose:
		_site.strike(hit, hit.way, energy, reach, push)
		return
	var structure: Structure = spot.structure
	var wide := reach
	while wide > NARROWEST:
		var piece := _site._piece_round(structure, spot.shard, spot.point, wide)
		var held := _site._held_by(structure, piece)
		var need: float = held.need * Tuning.value("strength")
		if need < energy:
			_site.fx.hit(structure.material_of(spot.shard), hit.position, hit.normal, energy * 0.25)
			_site._hurt(structure, spot.shard, spot.point, energy - need + energy * BREAKS_UP, wide)
			_drive_out(structure, piece, held.bonds, hit, energy, push)
			return
		wide -= NARROWER
	_site.strike(hit, hit.way, energy, reach, push)


func _drive_out(
	structure: Structure,
	piece: PackedInt32Array,
	bonds: PackedInt32Array,
	hit: Dictionary,
	energy: float,
	push: float
) -> void:
	var mass := 0.0
	for bond in bonds:
		structure.graph.bond_health[bond] = 0.0
		_site.show_damage(structure, bond, 1.0)
	for shard in piece:
		structure.graph.root_health[shard] = 0.0
		mass += structure.graph.mass[shard]
	var speed := minf(push, sqrt(energy / mass))
	for shard in piece:
		var out := structure.center[shard] - (hit.position as Vector3)
		var near := clampf(1.3 - out.length(), 0.4, 1.0)
		structure.kicks[shard] = ((hit.way as Vector3) + out * 0.35) * speed * near
	structure.notch.hit(structure, hit.way, energy)
	structure.needs_solve = true
	_site._let_go(structure, piece, true)
	structure.hit_at(hit.position, _site._clock)


## A maul splits the wood it meets along its grain, all of it at once; `side` is what the split is
## square to if the blow came from the end. Returns whether there was anything to split.
func cleave(hit: Dictionary, side: Vector3) -> bool:
	var spot := _site.ride(hit)
	if spot.is_empty():
		return false
	var structure: Structure = spot.structure
	var run := Cleft.run_of(structure, spot.shard)
	if run.is_empty():
		return false
	var frame: Transform3D = _site.ride_transform(spot)
	var home := (frame * structure.place).basis.inverse()
	for shard in run:
		_site._open_element(structure, structure.blueprint.element[shard])
	var whole := _site.canvas.spare(structure, run[0]) if Cleft.is_whole(structure, run) else -1
	var halves := _cleft.split(
		structure, run, whole, structure.place_back * spot.point, home * hit.way, home * side
	)
	if halves == null:
		return false
	if Cleft.has_pieces(structure, run):
		_site.canvas.split_up(structure, run)
	var around := _neighbours(structure, run)
	var debris: Debris = _site._debris.get(structure.group[spot.shard])
	if debris:
		_take_from(debris, run)
	else:
		_take_out(structure, run, spot.point)
	var across := home.inverse() * halves.across
	var on: Vector3 = (hit.way as Vector3) * Vector3(1, 0, 1) * GOES_ON + Vector3.UP * 0.6
	for part in halves.parts:
		var middle := Vector3.ZERO
		for shard in part:
			middle += halves.structure.center[shard] / part.size()
		var out := signf(
			(middle - (spot.point as Vector3)).dot(structure.place.basis * halves.across)
		)
		for shard in part:
			halves.structure.kicks[shard] = across * out * PARTS * randf_range(0.8, 1.3) + on
		var half := _site._launch(halves.structure, part, debris, Vector3.ZERO)
		if half:
			_site._slip_past(half, structure, [around])
	return true


## A blow of an axe at the trunk of a tree that stands takes this share of what it was built with,
## and when nothing is left the tree goes over. Returns false if no such trunk was hit.
func chop(hit: Dictionary, share: float) -> bool:
	var spot := _site.ride(hit)
	if spot.is_empty() or spot.structure.group[spot.shard] != 0:
		return false
	var structure: Structure = spot.structure
	if not Cleft.is_tree(structure.blueprint):
		return false
	var run := Cleft.run_of(structure, spot.shard)
	if run.is_empty() or Cleft.grain_of(structure, run).length() < STUMP:
		return false
	var graph := structure.graph
	var holds := false
	for bond in _site._cut_through(structure, spot.shard, spot.point, Vector3.UP):
		if bond < 0:
			graph.root_health[-1 - bond] = maxf(graph.root_health[-1 - bond] - share, 0.0)
			holds = holds or graph.root_health[-1 - bond] > 0.0
			continue
		graph.bond_health[bond] = maxf(graph.bond_health[bond] - share, 0.0)
		_site.show_damage(structure, bond, 1.0 - graph.bond_health[bond])
		holds = holds or graph.bond_health[bond] > 0.0
	structure.hit_at(spot.point, _site._clock)
	if not holds:
		_site._fell(structure, spot.point, hit.way)
	return true


## Shards of what stands that hold on to one of these.
func _neighbours(structure: Structure, shards: PackedInt32Array) -> PackedInt32Array:
	var graph := structure.graph
	var around := PackedInt32Array()
	for shard in shards:
		for link in range(graph.first[shard], graph.first[shard + 1]):
			var other := graph.links[link]
			if structure.group[other] == 0 and not shards.has(other):
				around.append(other)
	return around


## These shards of a building are used for something else. The rest finds out what held on to them.
func _take_out(structure: Structure, shards: PackedInt32Array, at: Vector3) -> void:
	var box := AABB(structure.center[shards[0]], Vector3.ZERO)
	var hole := PackedVector3Array()
	for shard in shards:
		_site._cut_loose(structure, shard)
		structure.stand_down(shard)
		structure.group[shard] = -1
		box = box.expand(structure.center[shard])
		hole.append(structure.center[shard])
	structure.wound_at(hole, _site._clock)
	structure.hit_at(at, _site._clock)
	_site._disturbed.append(box.grow(0.3))


## The same for something that has come off. What is left of it falls apart if need be.
func _take_from(debris: Debris, shards: PackedInt32Array) -> void:
	var structure := debris.structure
	var rest := PackedInt32Array()
	for shard in debris.shards:
		if shards.has(shard):
			structure.group[shard] = -1
		else:
			rest.append(shard)
	for shard in shards:
		var graph := structure.graph
		for link in range(graph.first[shard], graph.first[shard + 1]):
			graph.bond_health[graph.link_bonds[link]] = 0.0
	if rest.is_empty():
		_site._wake_those_on(debris)
		_site._remove(debris, false)
	else:
		_site.break_into(debris, structure, structure.graph.split(rest))


## The shards that a wedge at the point of a hit would crack, of one element only.
func round_wedge(hit: Dictionary) -> PackedInt32Array:
	var spot := _site.ride(hit)
	if spot.is_empty():
		return PackedInt32Array()
	var structure: Structure = spot.structure
	var plan := structure.blueprint
	if plan.element_first.is_empty():  # a splinter of something that broke before
		return PackedInt32Array([spot.shard])
	var element := plan.element[spot.shard]
	var all := PackedInt32Array()
	var box := AABB(structure.center[spot.shard], Vector3.ZERO)
	for shard in range(plan.element_first[element], plan.element_first[element + 1]):
		if structure.group[shard] == structure.group[spot.shard]:
			all.append(shard)
			box = box.expand(structure.center[shard])
	var sides := [box.size.x, box.size.y, box.size.z]
	sides.sort()
	if sides[1] < BROAD:
		return all
	var near := PackedInt32Array()
	for shard in all:
		if structure.center[shard].distance_to(spot.point) < ROUND_WEDGE or shard == spot.shard:
			near.append(shard)
	return near


## Opens hair cracks in it: `part` of the way to breaking.
func crack(hit: Dictionary, shards: PackedInt32Array, part: float) -> void:
	var spot := _site.ride(hit)
	if spot.is_empty():
		return
	var structure: Structure = spot.structure
	for shard in shards:
		_site._open_element(structure, structure.blueprint.element[shard])
		var give := structure.material_of(shard).give
		_site.canvas.bend(structure, shard, give * part * randf_range(0.4, 1.0))


## Those of these shards that have not come off since the wedge was set.
func _still_with(structure: Structure, start: int, shards: PackedInt32Array) -> PackedInt32Array:
	var owner := structure.group[start]
	var still := PackedInt32Array()
	for shard in shards:
		if structure.group[shard] == owner and (owner != 0 or structure.graph.standing[shard]):
			still.append(shard)
	return still


## The feathers have won: all these shards come out and apart, with a push away from the wedge.
func burst(hit: Dictionary, shards: PackedInt32Array) -> void:
	var spot := _site.ride(hit)
	if spot.is_empty():
		return
	var structure: Structure = spot.structure
	shards = _still_with(structure, spot.shard, shards)
	if shards.is_empty():
		return
	var material := structure.material_of(spot.shard)
	var debris: Debris = _site._debris.get(structure.group[spot.shard])
	var volume := 0.0
	for shard in shards:
		volume += structure.blueprint.volume[shard]
	_site.fx.snap(material, hit.position, volume)
	if debris and debris.shards.size() == 1:
		_site.hurt_debris(debris, spot.shard, hit.position, CRACKS, 1.0)
		return
	_part_lumps(structure, shards)
	if debris:
		_site.fall_apart(debris)
		return
	var home: Vector3 = spot.point
	var long := _long_way(structure, shards)
	for shard in shards:
		structure.graph.root_health[shard] = 0.0
		var out := structure.center[shard] - home + _any_way() * 0.3
		out -= long * out.dot(long)  # apart, not along: the ends of a post are held
		structure.kicks[shard] = (
			(out.normalized() + (hit.normal as Vector3) * 0.4 + _any_way() * 0.4)
			* BURSTS
			* randf_range(0.7, 1.3)
		)
	_site._splinters.note_blast(hit.position, CRACKS, FELT)  # the lumps crack further
	structure.notch.hit(structure, hit.way, CRACKS)
	structure.needs_solve = true
	_site._let_go(structure, shards, true)
	structure.hit_at(hit.position, _site.clock())


## Which way a post or a beam of these shards goes, or nothing if it is no such thing.
func _long_way(structure: Structure, shards: PackedInt32Array) -> Vector3:
	var box := AABB(structure.center[shards[0]], Vector3.ZERO)
	for shard in shards:
		box = box.expand(structure.center[shard])
	var axis := box.get_longest_axis()
	return axis if box.size.dot(Vector3.ONE - axis) < BROAD else Vector3.ZERO


func _any_way() -> Vector3:
	return Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1))


## Cuts the joints of these shards with all others and most of those between them.
func _part_lumps(structure: Structure, shards: PackedInt32Array) -> void:
	var graph := structure.graph
	var inside: Dictionary[int, bool] = {}
	for shard in shards:
		inside[shard] = true
	for shard in shards:
		for link in range(graph.first[shard], graph.first[shard + 1]):
			var bond := graph.link_bonds[link]
			if graph.bond_health[bond] <= 0.0:
				continue
			if inside.has(graph.links[link]) and (shard > graph.links[link] or randf() < HOLDS_ON):
				continue
			graph.bond_health[bond] = 0.0
			_site.show_damage(structure, bond, 1.0)
