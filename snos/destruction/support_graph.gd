class_name SupportGraph
extends RefCounted
## What holds what in one building: shards joined by bonds, some shards stand on the ground.
## Pure data in packed arrays. Weight flows down the easiest way to the ground: standing on
## something is easy, leaning on a side neighbour is harder, hanging is hardest.

const FAR := 1 << 30
## Weight finds its way round a hole within a few metres. A joint farther than NEAR from the wound
## gives way only to a strain that grows with every metre: the roof does not crack from a hole at
## the foot of the wall.
const NEAR := 0.8
const SPREADS := 0.5
## Beyond so many sizes of the hole nothing feels it at all.
const FELT := 1.0
## A shard hangs on a joint that goes down less steeply than this: nothing is under it.
const STEEP := 0.35

const BUCKETS := 64

## How much a load that hangs off to the side bends a joint: share per joint width.
const BENDING := 2.0

var mass := PackedFloat32Array()
## Kilograms of loose debris that lie on each shard.
var burden := PackedFloat32Array()
var center := PackedVector3Array()
var bond_middle := PackedVector3Array()
## Width of each joint, metres.
var bond_width := PackedFloat32Array()
var anchored := PackedInt32Array()
## 1 while the shard is part of the standing building.
var standing := PackedByteArray()
var bond_a := PackedInt32Array()
var bond_b := PackedInt32Array()
## 1 is sound, 0 is broken.
var bond_health := PackedFloat32Array()
## The same for the hold a shard has in the ground; 0 for those that never stood on it.
var root_health := PackedFloat32Array()
## Groups that lost the ground, filled by solve().
var islands: Array[PackedInt32Array] = []
## Bonds that carry more than they can, bond -> load / capacity, filled by solve().
var overloaded: Dictionary[int, float] = {}
## Those of them that hold something with nothing under it.
var bare: Dictionary[int, bool] = {}
## Where the building was hit or lost something lately. Without any every overloaded joint counts.
var wounds := PackedVector3Array()
## Metres from each overloaded joint to the nearest wound.
var away: Dictionary[int, float] = {}

## Milliseconds the last solve() took.
var spent_ms := 0.0

## Neighbours of shard i sit in links[first[i]] … links[first[i + 1] - 1].
var first := PackedInt32Array()
var links := PackedInt32Array()
var link_bonds := PackedInt32Array()
# What link i carries when its shard rests on that neighbour; how hard it is for the neighbour
# to reach the ground through this shard.
var _link_capacity := PackedFloat32Array()
var _link_cost := PackedInt32Array()


## rest_on_b[bond] is what the bond carries when shard a rests on shard b, rest_on_a the other way.
func setup(
	rest_on_b: PackedFloat32Array,
	rest_on_a: PackedFloat32Array,
	cost_on_b: PackedInt32Array,
	cost_on_a: PackedInt32Array
) -> void:
	var count := mass.size()
	var bonds := bond_a.size()
	standing.resize(count)
	burden.resize(count)
	bond_health.resize(bonds)
	first.resize(count + 1)
	first.fill(0)
	for bond in bonds:
		first[bond_a[bond] + 1] += 1
		first[bond_b[bond] + 1] += 1
	for i in count:
		first[i + 1] += first[i]
	links.resize(bonds * 2)
	link_bonds.resize(bonds * 2)
	_link_capacity.resize(bonds * 2)
	_link_cost.resize(bonds * 2)
	var cursor := first.duplicate()
	for bond in bonds:
		var a := bond_a[bond]
		var b := bond_b[bond]
		var at := cursor[a]
		links[at] = b
		link_bonds[at] = bond
		_link_capacity[at] = rest_on_b[bond]
		_link_cost[at] = clampi(cost_on_a[bond], 1, BUCKETS - 1)
		cursor[a] += 1
		at = cursor[b]
		links[at] = a
		link_bonds[at] = bond
		_link_capacity[at] = rest_on_a[bond]
		_link_cost[at] = clampi(cost_on_b[bond], 1, BUCKETS - 1)
		cursor[b] += 1
	restore()


func restore() -> void:
	standing.fill(1)
	bond_health.fill(1.0)
	burden.fill(0.0)
	root_health = PackedFloat32Array(Array(anchored))
	islands.clear()
	overloaded.clear()


## The same building at another place: only what depends on the place is new.
func copy_for(
	new_center: PackedVector3Array, new_middle: PackedVector3Array, new_mass: PackedFloat32Array
) -> SupportGraph:
	var copy := snapshot()
	copy.bond_a = bond_a
	copy.bond_b = bond_b
	copy.center = new_center
	copy.bond_middle = new_middle
	copy.mass = new_mass
	return copy


## A copy that another thread may solve while the game goes on breaking this one.
func snapshot() -> SupportGraph:
	var copy := SupportGraph.new()
	for key: StringName in [
		&"mass",
		&"center",
		&"bond_middle",
		&"bond_width",
		&"anchored",
		&"first",
		&"links",
		&"link_bonds",
		&"_link_capacity",
		&"_link_cost"
	]:
		copy.set(key, get(key))  # never change after setup
	copy.standing = standing.duplicate()
	copy.bond_health = bond_health.duplicate()
	copy.burden = burden.duplicate()
	copy.root_health = root_health.duplicate()
	return copy


## Finds what lost the ground and which bonds are overloaded. load_factor scales all weights.
func solve(load_factor := 1.0) -> void:
	var began := Time.get_ticks_usec()
	_solve(load_factor, standing, root_health, true)
	_measure_wounds()
	spent_ms = (Time.get_ticks_usec() - began) / 1000.0


## How far from the wound each overloaded joint is, and which of them do not feel it.
func _measure_wounds() -> void:
	away.clear()
	if wounds.is_empty():
		return
	var hole := AABB(wounds[0], Vector3.ZERO)
	for wound in wounds:
		hole = hole.expand(wound)
	var reach := NEAR + FELT * hole.get_longest_axis_size()
	for bond: int in overloaded.keys():
		var nearest := INF
		for wound in wounds:
			nearest = minf(nearest, bond_middle[bond].distance_squared_to(wound))
		nearest = sqrt(nearest)
		if nearest <= reach and overloaded[bond] >= 1.0 + SPREADS * (nearest - NEAR):
			away[bond] = nearest
		else:
			overloaded.erase(bond)


## Same question for a chunk that hits something: it rests on `feet` and weighs load_factor times
## more while it brakes. The standing building is not touched.
func solve_chunk(shards: PackedInt32Array, feet: PackedInt32Array, load_factor: float) -> void:
	var members := PackedByteArray()
	members.resize(mass.size())
	for shard in shards:
		members[shard] = 1
	var ground := PackedFloat32Array()
	ground.resize(mass.size())
	for shard in feet:
		ground[shard] = 1.0
	_solve(load_factor, members, ground, false)


func _solve(
	load_factor: float, members: PackedByteArray, ground: PackedFloat32Array, burdened: bool
) -> void:
	var way := _find_ways_down(members, ground)
	var order: PackedInt32Array = way[0]
	var distance: PackedInt32Array = way[1]
	_pass_weight(order, distance, load_factor, burdened)
	islands.clear()
	for i in mass.size():
		if members[i] and distance[i] == FAR:
			islands.append(_collect(i, distance, members))


## The building stands as it was built: joints that took more than `ease` of their strength get
## as much more strength as they need.
func reinforce(ease: float) -> void:
	for attempt in 30:
		solve(1.0 / ease)
		if overloaded.is_empty():
			return
		for link in links.size():
			var bond := link_bonds[link]
			if overloaded.has(bond):
				_link_capacity[link] *= overloaded[bond] * 1.05


## Shards in order of how easy their way to the ground is, and that ease (buckets instead of a heap).
func _find_ways_down(members: PackedByteArray, ground: PackedFloat32Array) -> Array:
	var count := mass.size()
	var distance := PackedInt32Array()
	distance.resize(count)
	distance.fill(FAR)
	var order := PackedInt32Array()
	var done := PackedByteArray()
	done.resize(count)
	var buckets: Array[PackedInt32Array] = []
	for i in BUCKETS:
		buckets.append(PackedInt32Array())
	var waiting := 0
	for i in count:
		if ground[i] > 0.0 and members[i]:
			distance[i] = 0
			buckets[0].append(i)
			waiting += 1
	var reach := 0
	while waiting > 0:
		var slot := reach % BUCKETS
		var current := buckets[slot]
		buckets[slot] = PackedInt32Array()
		waiting -= current.size()
		for shard in current:
			if done[shard]:
				continue
			done[shard] = 1
			order.append(shard)
			for link in range(first[shard], first[shard + 1]):
				var other := links[link]
				if done[other] or not members[other] or bond_health[link_bonds[link]] <= 0.0:
					continue
				var next := reach + _link_cost[link]
				if next < distance[other]:
					distance[other] = next
					buckets[next % BUCKETS].append(other)
					waiting += 1
		reach += 1
	return [order, distance]


func _pass_weight(
	order: PackedInt32Array, distance: PackedInt32Array, load_factor: float, burdened: bool
) -> void:
	overloaded.clear()
	bare.clear()
	var carried := mass.duplicate()
	# Where the carried weight sits, multiplied by the weight.
	var at_x := PackedFloat32Array()
	var at_z := PackedFloat32Array()
	at_x.resize(mass.size())
	at_z.resize(mass.size())
	for shard in order:
		if burdened:
			carried[shard] += burden[shard]
		var place := center[shard]
		at_x[shard] = place.x * carried[shard]
		at_z[shard] = place.z * carried[shard]
	var passes_on := _find_what_passes(order, distance)
	for at in range(order.size() - 1, -1, -1):
		var shard := order[at]
		var here := distance[shard]
		if here == 0:
			continue
		var from := first[shard]
		var to := first[shard + 1]
		var weight := carried[shard]
		var share := weight / passes_on[shard]
		var x := at_x[shard] / weight
		var z := at_z[shard] / weight
		for link in range(from, to):
			var bond := link_bonds[link]
			var support := links[link]
			if bond_health[bond] > 0.0 and distance[support] < here:
				var strength := _link_capacity[link] * bond_health[bond]
				var part := share * minf(strength, passes_on[support])
				carried[support] += part
				at_x[support] += part * x
				at_z[support] += part * z
				var middle := bond_middle[bond]
				var arm := Vector2(middle.x - x, middle.z - z).length()
				var strain := part / strength * load_factor
				strain *= 1.0 + BENDING * arm / bond_width[bond]
				if strain > 1.0:
					overloaded[bond] = strain
					var down := center[shard] - center[support]
					if down.y < down.length() * STEEP:
						bare[bond] = true


## Kilograms each shard can pass on towards the ground. A brick over a hole passes on little, so what
## lies on it leans on its neighbours instead: a wall bridges a hole.
func _find_what_passes(order: PackedInt32Array, distance: PackedInt32Array) -> PackedFloat32Array:
	var passes_on := PackedFloat32Array()
	passes_on.resize(mass.size())
	for shard in order:
		var here := distance[shard]
		if here == 0:
			passes_on[shard] = INF
			continue
		var sum := 0.0
		for link in range(first[shard], first[shard + 1]):
			var health := bond_health[link_bonds[link]]
			var support := links[link]
			if health > 0.0 and distance[support] < here:
				sum += minf(_link_capacity[link] * health, passes_on[support])
		passes_on[shard] = sum
	return passes_on


func _collect(start: int, distance: PackedInt32Array, members: PackedByteArray) -> PackedInt32Array:
	var group := PackedInt32Array([start])
	distance[start] = 0
	var at := 0
	while at < group.size():
		var shard := group[at]
		at += 1
		for link in range(first[shard], first[shard + 1]):
			var other := links[link]
			if distance[other] == FAR and members[other] and bond_health[link_bonds[link]] > 0.0:
				distance[other] = 0
				group.append(other)
	return group


## Groups of these shards that still hold together by sound bonds.
func split(shards: PackedInt32Array) -> Array[PackedInt32Array]:
	var left: Dictionary[int, bool] = {}
	for shard in shards:
		left[shard] = true
	var parts: Array[PackedInt32Array] = []
	for start in shards:
		if not left.has(start):
			continue
		left.erase(start)
		var part := PackedInt32Array([start])
		var at := 0
		while at < part.size():
			var shard := part[at]
			at += 1
			for link in range(first[shard], first[shard + 1]):
				var other := links[link]
				if left.has(other) and bond_health[link_bonds[link]] > 0.0:
					left.erase(other)
					part.append(other)
		parts.append(part)
	return parts
