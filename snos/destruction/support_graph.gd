class_name SupportGraph
extends RefCounted
## What holds what in one building: shards joined by bonds, some shards stand on the ground.
## Pure data in packed arrays. Weight flows down the easiest way to the ground: standing on
## something is easy, leaning on a side neighbour is harder, hanging is hardest. What is too much for
## a joint looks for other ways, a little more with each calculation.

const FAR := 1 << 30
## Weight finds its way round a hole within a few metres. A joint farther than NEAR from the wound
## gives way only to a strain that grows with every metre: the roof does not crack from a hole at
## the foot of the wall.
const NEAR := 0.8
const SPREADS := 0.5
## Beyond so many sizes of the hole nothing feels it at all.
const FELT := 1.0
## A collapse dies away with the distance from the blows: beyond `room` a joint gives way only to a
## strain that grows by this share with every metre.
const DIES_AWAY := 0.5
## Metres between two holes that count as two.
const APART := 2.0
## A shard hangs on a joint that goes down less steeply than this: nothing is under it.
const STEEP := 0.35

## Ways are told apart up to this cost of one link; a building is built with at most HARDEST, so
## that there is room for what the weight learns to avoid.
const BUCKETS := 256
const HARDEST := 63
## How much a load that hangs off to the side bends a joint: share per joint width.
const BENDING := 0.7

## In one calculation a joint counts no worse than with so many times the load it can carry: a stray
## way through a weak brick must not break it before the weight has found a better one.
const WORST := 3.0
## A joint that was too weak again and again still counts with this share of its strength.
const LEAST_EASE := 0.05
## A joint that carries its load again is forgiven: each time something changed it comes so much
## closer to what it was as built.
const FORGIVEN := 0.1
## What a joint carries is a mean of the last calculations: the newest counts with at least this
## share, and with most of it when something has just given way.
const LEAST_NEWS := 0.2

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
## The blows that started it, and how many metres round them everything comes down that is too
## weak. Without any blow a collapse goes on as far as it can.
var blows := PackedVector3Array()
var room := 0.0
## A frame of columns: a collapse dies away to the sides, not upwards.
var frame := false
## By how much more a joint must be strained by now, because the last blow was long ago.
var tired := 0.0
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
# The same joint seen from the other shard, and its bending arm for one metre.
var _link_back := PackedInt32Array()
var _link_bend := PackedFloat32Array()

# One calculation: what each link carried in all the passes together, and their weight.
var _felt := PackedFloat32Array()
var _passed := 0.0
# The last pass: shards from the ground up, how far each is from it, the links under the n-th of
# them down[ends[n - 1]] … down[ends[n] - 1], what each of these carries before it breaks, the
# kilograms it and each shard could pass on.
var _order := PackedInt32Array()
var _distance := PackedInt32Array()
var _down := PackedInt32Array()
var _hold := PackedFloat32Array()
var _able := PackedFloat32Array()
var _ends := PackedInt32Array()
var _passes_on := PackedFloat32Array()
# The link of each overloaded bond.
var _strained: Dictionary[int, int] = {}
# What the calculations of this building have learned; copies share it, only solve() touches it.
var _ways := Ways.new()


## How the weight of one building goes down by now, kept from one calculation to the next.
class Ways:
	extends RefCounted
	## How hard each link is and what share of its strength counts when the weight looks for its
	## way; empty while all is as it was built.
	var cost := PackedInt32Array()
	var ease := PackedFloat32Array()
	## The links where these two are not as built.
	var learned: Dictionary[int, bool] = {}
	## The mean of what each link carried in the passes, multiplied by `passed`.
	var felt := PackedFloat32Array()
	var passed := 0.0
	var strained: Dictionary[int, int] = {}
	## Passes since something changed.
	var calm := 0


class Hole:
	extends RefCounted
	var box := AABB()
	var wounds := PackedVector3Array()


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
	_link_back.resize(bonds * 2)
	_link_bend.resize(bonds * 2)
	var cursor := first.duplicate()
	for bond in bonds:
		var a := bond_a[bond]
		var b := bond_b[bond]
		var at := cursor[a]
		_link_back[at] = cursor[b]
		_link_back[cursor[b]] = at
		_link_bend[at] = BENDING / bond_width[bond]
		_link_bend[cursor[b]] = BENDING / bond_width[bond]
		links[at] = b
		link_bonds[at] = bond
		_link_capacity[at] = rest_on_b[bond]
		_link_cost[at] = clampi(cost_on_a[bond], 1, HARDEST)
		cursor[a] += 1
		at = cursor[b]
		links[at] = a
		link_bonds[at] = bond
		_link_capacity[at] = rest_on_a[bond]
		_link_cost[at] = clampi(cost_on_b[bond], 1, HARDEST)
		cursor[b] += 1
	restore()


func restore() -> void:
	standing.fill(1)
	bond_health.fill(1.0)
	burden.fill(0.0)
	root_health = PackedFloat32Array(Array(anchored))
	islands.clear()
	overloaded.clear()
	_ways = Ways.new()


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
	copy._ways = Ways.new()
	return copy


## Shards without a single joint.
func lie_loose(where: PackedVector3Array, kilograms: PackedFloat32Array) -> void:
	center = where
	mass = kilograms
	first.resize(mass.size() + 1)
	standing.resize(mass.size())
	root_health.resize(mass.size())


## A copy that another thread may solve while the game goes on breaking this one.
func snapshot() -> SupportGraph:
	var copy := SupportGraph.new()
	for key: StringName in [
		&"mass",
		&"center",
		&"bond_middle",
		&"bond_width",
		&"anchored",
		&"frame",
		&"first",
		&"links",
		&"link_bonds",
		&"_link_capacity",
		&"_link_cost",
		&"_link_back",
		&"_link_bend"
	]:
		copy.set(key, get(key))  # never change after setup
	copy.standing = standing.duplicate()
	copy.bond_health = bond_health.duplicate()
	copy.burden = burden.duplicate()
	copy.root_health = root_health.duplicate()
	copy._ways = _ways
	return copy


## Finds what lost the ground and which bonds are overloaded. load_factor scales all weights.
## Each calculation goes on from the last one: a joint that carried too much is a harder way by now,
## so that its load spreads to the neighbours, and it stays overloaded only if they cannot help.
## `changed` tells that something broke or fell since then. What explosions have shaken loose
## forgives nothing.
func solve(load_factor := 1.0, changed := true, forgiving := true) -> void:
	var began := Time.get_ticks_usec()
	if _ways.felt.is_empty():
		_begin()
	else:
		_felt = _ways.felt
		_passed = _ways.passed
		_strained = _ways.strained
		if _passed > 1.0e6:
			for link in _felt.size():
				_felt[link] /= _passed
			_passed = 1.0
		if changed and forgiving:
			_forgive()
		_spread(load_factor)
	_ways.calm = 2 if changed and _ways.calm > 0 else _ways.calm + 1
	var news := maxf(2.0 / (_ways.calm + 1), LEAST_NEWS)
	var cost := _link_cost if _ways.cost.is_empty() else _ways.cost
	_find_ways_down(standing, root_health, cost, _ways.ease)
	_pass_weight(load_factor, true, _passed * news / (1.0 - news) if _passed > 0.0 else 1.0)
	_find_islands(standing)
	_ways.felt = _felt
	_ways.passed = _passed
	_ways.strained = _strained
	_measure_wounds()
	spent_ms = (Time.get_ticks_usec() - began) / 1000.0


## As solve(), but when it finds joints overloaded it asks once more, so that a slow phone, which
## gets few answers, does not wait long for the weight to find its way.
func solve_twice(load_factor: float, changed: bool, forgiving: bool) -> void:
	solve(load_factor, changed, forgiving)
	if overloaded.is_empty() or not islands.is_empty():
		return
	var spent := spent_ms
	solve(load_factor, false)
	spent_ms += spent


func _begin() -> void:
	_felt = PackedFloat32Array()  # the old one may belong to _ways
	_felt.resize(links.size())
	_passed = 0.0
	_strained = {}


## What a joint cannot carry looks for other ways down next time.
func _spread(load_factor: float) -> void:
	for bond in _strained:
		var link := _strained[bond]
		var hold := _link_capacity[link] * bond_health[bond]
		if hold <= 0.0:
			continue
		var strain := _felt[link] * load_factor / (_passed * hold)
		if strain <= 1.0:
			continue
		if _ways.cost.is_empty():
			_ways.cost = _link_cost.duplicate()
			_ways.ease.resize(links.size())
			_ways.ease.fill(1.0)
		var harder := minf(strain, WORST)
		for way: int in [link, _link_back[link]]:
			_ways.cost[way] = mini(ceili(_ways.cost[way] * harder), BUCKETS - 1)
			_ways.ease[way] = maxf(_ways.ease[way] / strain, LEAST_EASE)
			_ways.learned[way] = true


func _forgive() -> void:
	for link: int in _ways.learned.keys():
		if _strained.has(link_bonds[link]):
			continue
		var built := _link_cost[link]
		var cost := _ways.cost[link] - ceili((_ways.cost[link] - built) * FORGIVEN)
		var ease := lerpf(_ways.ease[link], 1.0, FORGIVEN)
		if cost <= built and ease > 0.98:
			ease = 1.0
			_ways.learned.erase(link)
		_ways.cost[link] = cost
		_ways.ease[link] = ease


## How far from the wound each overloaded joint is, and which of them do not feel it: a hole is felt
## about as far round it as it is wide.
func _measure_wounds() -> void:
	away.clear()
	if wounds.is_empty():
		return
	var holes := _find_holes()
	for bond: int in overloaded.keys():
		var point := bond_middle[bond]
		var nearest := INF
		var reach := 0.0
		for hole in holes:
			var felt := NEAR + FELT * hole.box.get_longest_axis_size()
			var level := minf(point.y, hole.box.end.y) if frame else point.y
			if not hole.box.grow(felt).has_point(Vector3(point.x, level, point.z)):
				continue
			var distance := _nearest(point, hole.wounds)
			if distance < nearest:
				nearest = distance
				reach = felt
		nearest = sqrt(nearest)
		var asked := 1.0 + SPREADS * (nearest - NEAR)
		if not blows.is_empty():
			var far := sqrt(_nearest(point, blows))
			asked += maxf(far - room, 0.0) * DIES_AWAY + tired
		if nearest <= reach and overloaded[bond] >= asked:
			away[bond] = nearest
		else:
			overloaded.erase(bond)


## Square of the metres from a joint to the nearest of these wounds or blows. In a frame those
## upwards do not count: with its columns gone all floors over the hole hang in the air alike.
func _nearest(point: Vector3, spots: PackedVector3Array) -> float:
	var least := INF
	if frame:
		for spot in spots:
			spot.y = maxf(spot.y, point.y)
			least = minf(least, point.distance_squared_to(spot))
		return least
	for spot in spots:
		least = minf(least, point.distance_squared_to(spot))
	return least


## Wounds near each other are one hole; two holes at two ends of a building are not a big one.
func _find_holes() -> Array[Hole]:
	var holes: Array[Hole] = []
	for wound in wounds:
		var mine := Hole.new()
		mine.box = AABB(wound, Vector3.ZERO)
		mine.wounds.append(wound)
		for n in range(holes.size() - 1, -1, -1):
			if not holes[n].box.grow(APART).has_point(wound):
				continue
			mine.box = mine.box.merge(holes[n].box)
			mine.wounds.append_array(holes[n].wounds)
			holes.remove_at(n)
		holes.append(mine)
	return holes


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
	_begin()
	_find_ways_down(members, ground, _link_cost, PackedFloat32Array())
	_pass_weight(load_factor, false, 1.0)
	_find_islands(members)


func _find_islands(members: PackedByteArray) -> void:
	islands.clear()
	var seen := _distance.duplicate()
	for i in mass.size():
		if members[i] and seen[i] == FAR:
			islands.append(_collect(i, seen, members))


## The building stands as it was built: joints that took more than `ease` of their strength get
## as much more strength as they need.
func reinforce(ease: float) -> void:
	for attempt in 30:
		_begin()
		_find_ways_down(standing, root_health, _link_cost, PackedFloat32Array())
		_pass_weight(1.0 / ease, true, 1.0)
		if overloaded.is_empty():
			return
		for link in links.size():
			var bond := link_bonds[link]
			if overloaded.has(bond):
				_link_capacity[link] *= overloaded[bond] * 1.05


## Shards in order of how easy their way to the ground is, that ease (buckets instead of a heap), and
## the kilograms each can pass on towards the ground. A brick over a hole passes on little, so what
## lies on it leans on its neighbours instead: a wall bridges a hole.
func _find_ways_down(
	members: PackedByteArray,
	ground: PackedFloat32Array,
	cost: PackedInt32Array,
	ease: PackedFloat32Array
) -> void:
	var count := mass.size()
	var learned := not ease.is_empty()
	var distance := PackedInt32Array()
	distance.resize(count)
	distance.fill(FAR)
	var order := PackedInt32Array()
	var done := PackedByteArray()
	done.resize(count)
	var passes_on := PackedFloat32Array()
	passes_on.resize(count)
	var down := PackedInt32Array()
	var holds := PackedFloat32Array()
	var able := PackedFloat32Array()
	var ends := PackedInt32Array()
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
		if current.is_empty():
			reach += 1
			continue
		buckets[slot] = PackedInt32Array()
		waiting -= current.size()
		for shard in current:
			if done[shard]:
				continue
			done[shard] = 1
			order.append(shard)
			var sum := 0.0
			for link in range(first[shard], first[shard + 1]):
				var health := bond_health[link_bonds[link]]
				if health <= 0.0:
					continue
				var other := links[link]
				if done[other]:  # whatever is nearer to the ground is done by now
					if distance[other] < reach:
						var hold := health * _link_capacity[link]
						var part := minf(hold * ease[link] if learned else hold, passes_on[other])
						down.append(link)
						holds.append(hold)
						able.append(part)
						sum += part
					continue
				var next := reach + cost[link]
				if next < distance[other] and members[other]:
					distance[other] = next
					buckets[next % BUCKETS].append(other)
					waiting += 1
			passes_on[shard] = sum if reach > 0 else INF
			ends.append(down.size())
		reach += 1
	_order = order
	_distance = distance
	_down = down
	_hold = holds
	_able = able
	_ends = ends
	_passes_on = passes_on


## Lets the weight down the ways just found. This pass counts `news` times in the mean of all.
func _pass_weight(load_factor: float, burdened: bool, news: float) -> void:
	_passed += news
	var limit := _passed / load_factor
	var most := WORST / load_factor
	overloaded.clear()
	bare.clear()
	var before := _strained
	_strained = {}
	for bond in before:
		var link := before[bond]
		var hold := _link_capacity[link] * bond_health[bond]
		if hold <= 0.0 or not standing[links[link]] or not standing[links[_link_back[link]]]:
			continue
		if _felt[link] > limit * hold:
			_strain(bond, link, _felt[link] / (limit * hold))
	var carried := mass.duplicate()
	# Where the carried weight sits, multiplied by the weight.
	var at_x := PackedFloat32Array()
	var at_z := PackedFloat32Array()
	at_x.resize(mass.size())
	at_z.resize(mass.size())
	for at in range(_order.size() - 1, 0, -1):
		var from := _ends[at - 1]
		var to := _ends[at]
		if from == to:
			continue
		var shard := _order[at]
		var own := mass[shard]
		if burdened:
			own += burden[shard]
			carried[shard] += burden[shard]
		var weight := carried[shard]
		var place := center[shard]
		var x := (at_x[shard] + place.x * own) / weight
		var z := (at_z[shard] + place.z * own) / weight
		var share := weight / _passes_on[shard]
		for n in range(from, to):
			var link := _down[n]
			var part := share * _able[n]
			var support := links[link]
			carried[support] += part
			at_x[support] += part * x
			at_z[support] += part * z
			var middle := bond_middle[link_bonds[link]]
			var aside := middle.x - x
			var along := middle.z - z
			var arm := sqrt(aside * aside + along * along)
			var load := minf(part * (1.0 + arm * _link_bend[link]), most * _hold[n])
			var felt := _felt[link] + news * load
			_felt[link] = felt
			if felt > limit * _hold[n]:
				_strain(link_bonds[link], link, felt / (limit * _hold[n]))


func _strain(bond: int, link: int, times: float) -> void:
	overloaded[bond] = times
	_strained[bond] = link
	var down := center[links[_link_back[link]]] - center[links[link]]
	if down.y < down.length() * STEEP:
		bare[bond] = true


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
