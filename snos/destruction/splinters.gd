class_name Splinters
extends RefCounted
## What breaks in the air and on the ground. Shards that came off and are still big, a length of a
## trunk or half a slab, break once more: into the pieces that were cut for them beforehand.

## So many in one tick, and only while no more than this share of the bodies that may move at once is
## moving, for every metre from the middle of the piece to its end: in a big collapse the phone has
## enough to do, there only the biggest break.
const PER_TICK := 3
const ROOM := 0.6
const ROOM_FOR_BIG := 1.0
## Those that found no room wait for it so many seconds and then break one after another, so many
## ticks apart: a heap goes on cracking for a while after a collapse.
const WAITS := 12.0
const CRACKS := 4
## Weaker blows than this share of its strength leave it as it was.
const NOTICED := 0.12
## Share of the speed of the blow at which the pieces part, and metres per second at most.
const BURSTS := 0.35
const PARTS_AT := 2.4
## What an explosion tore out breaks this many seconds later: first it must be out of its hole.
const BLOWN_AFTER := 0.08
## An explosion is felt by what comes loose within so many seconds after it.
const FELT := 0.5
const NEAREST := 0.35
## Seconds a landing chunk takes to brake: shorter means harder.
const BRAKING := 0.04
## A trunk, a post or a lump of wall longer than this, metres from its middle to its end, and of no
## more than so many shards snaps when it slaps down: once a metre and at most in so many places, so
## far apart, the thickest that the blow is enough for; each takes at most such a share of the rest.
const LONG := 0.8
const FEW := 30
const SNAPS := 6
const APART := 0.9
const SNAP_SHARE := 0.7
## What throws sparks bends and does not snap.
const METAL := &"spark"

var _site: Demolition
var _left := PER_TICK
## Debris that has yet to feel a blow: [piece, where, joules, when it is due].
var _due: Array[Array] = []
var _blast := {}
## Pieces that took enough but found no room, and until when they wait.
var _cracked: Array[Debris] = []
var _until := PackedFloat32Array()
var _turn := 0


func _init(site: Demolition) -> void:
	_site = site


func clear() -> void:
	_due.clear()
	_cracked.clear()
	_until.clear()
	_blast.clear()


## Has it room for the parts of one more that is so big?
func has_room(reach := 0.0) -> bool:
	return _site.crowd() < clampf(reach * ROOM, ROOM, ROOM_FOR_BIG)


func tick() -> void:
	_left = PER_TICK
	_turn = (_turn + 1) % CRACKS
	if _turn == 0 and not _cracked.is_empty() and has_room():
		_crack_next()
	if _due.is_empty():
		return
	var now := _due
	_due = []
	for next in now:
		var debris: Debris = next[0]
		if not _site.has(debris):
			continue
		if next[3] > _site.clock() or _left <= 0:
			_due.append(next)
			continue
		var from: Vector3 = next[1]
		_site.hurt_debris(debris, debris.nearest_shard(from), from, next[2], debris.reach + 0.5)


func _crack_next() -> void:
	while not _cracked.is_empty():
		var debris: Debris = _cracked.pop_front()
		var until := _until[0]
		_until.remove_at(0)
		if _site.has(debris) and _site.clock() < until:
			hit(debris, debris.now.origin + Vector3.DOWN * debris.reach, 0.0)
			return


func note_blast(point: Vector3, energy: float, radius: float) -> void:
	_blast = {"point": point, "energy": energy, "radius": radius, "time": _site.clock()}


## Something has just come loose. The part of an explosion that it was in the way of goes into it.
func watch(debris: Debris) -> void:
	if _blast.is_empty() or _site.clock() - _blast.time > FELT or not has_room(debris.reach):
		return
	var distance := debris.now.origin.distance_to(_blast.point)
	if distance > _blast.radius + debris.reach:
		return
	distance = maxf(distance - debris.reach * 0.5, NEAREST)
	var share := pow(debris.volume, 2.0 / 3.0) / (4.0 * PI * distance * distance)
	var due := _site.clock() + BLOWN_AFTER
	_due.append([debris, _blast.point, _blast.energy * minf(share, 0.5), due])


## Something of several shards came down. Returns whether it fell apart.
func land(debris: Debris, impact: Dictionary) -> bool:
	var crushed := debris.shards.size() >= Demolition.CHUNK and _crush(debris, impact)
	var snapped := _slap(debris, impact)
	return (crushed or snapped) and _site.fall_apart(debris)


## A big chunk landed: joints that cannot stop the mass above them give way at once.
func _crush(debris: Debris, impact: Dictionary) -> bool:
	if _site.clock() - debris.crushed_at < 0.12 or impact.feet.is_empty():
		return false
	debris.crushed_at = _site.clock()
	var structure := debris.structure
	var load_factor: float = 1.0 + impact.change * Tuning.value("impact") / (BRAKING * 9.8)
	load_factor *= Tuning.value("weight") / Tuning.value("strength")
	structure.graph.solve_chunk(debris.shards, impact.feet, load_factor)
	if structure.graph.overloaded.is_empty():
		return false
	_site.snap(structure, structure.graph.overloaded)
	# What is not stopped by its feet keeps most of its speed.
	debris.velocity = debris.velocity.lerp(impact.was, 0.6)
	return true


## Breaks joints of a long piece, across its trunk. Returns whether any broke.
func _slap(debris: Debris, impact: Dictionary) -> bool:
	var count := debris.shards.size()
	if count < 2 or count >= FEW or debris.reach < LONG or not has_room(debris.reach):
		return false
	var structure := debris.structure
	var graph := structure.graph
	var speed: float = (impact.was as Vector3).length()
	# It turns as it falls: its far end is faster than its middle.
	var energy: float = debris.mass * speed * minf(impact.change, speed) * Tuning.value("impact")
	var strength := Tuning.value("strength")
	var needs: Dictionary[int, float] = {}
	for shard in debris.shards:
		if structure.material_of(shard).chip == METAL:
			continue
		for link in range(graph.first[shard], graph.first[shard + 1]):
			var bond := graph.link_bonds[link]
			if graph.bond_health[bond] <= 0.0 or needs.has(bond):
				continue
			needs[bond] = structure.bond_toughness(bond) * graph.bond_health[bond] * strength
	var bonds := needs.keys()
	bonds.sort_custom(func(a: int, b: int) -> bool: return needs[a] > needs[b])
	var snapped := PackedVector3Array()
	var most := clampi(ceili(debris.reach), 1, SNAPS)
	for bond: int in bonds:
		var at := structure.bond_middle[bond]
		if needs[bond] > energy * SNAP_SHARE or _is_near(at, snapped):
			continue
		energy -= needs[bond]
		graph.bond_health[bond] = 0.0
		_site.show_damage(structure, bond, 1.0)
		snapped.append(at)
		if snapped.size() == most:
			break
	return not snapped.is_empty()


func _is_near(point: Vector3, others: PackedVector3Array) -> bool:
	for other in others:
		if other.distance_squared_to(point) < APART * APART:
			return true
	return false


## A blow of so many joules on a lone shard; one weaker than the share `noticed` of what it stands
## leaves no trace. Returns whether it broke.
func hit(debris: Debris, point: Vector3, energy: float, noticed := NOTICED) -> bool:
	var parts := _parts(debris)
	if parts.y == 0:
		return false
	var structure := debris.structure
	var shard := debris.shards[0]
	var material := structure.material_of(shard)
	var need := material.toughness * structure.root_area(shard) * Tuning.value("strength")
	if energy < need * noticed and not debris.waits:
		return false
	debris.worn += energy / need
	if debris.worn < 1.0:
		return false
	if not has_room(debris.reach):
		if not debris.waits:
			debris.waits = true
			_cracked.append(debris)
			_until.append(_site.clock() + WAITS)
		return false
	if _left <= 0:
		_due.append([debris, point, energy, _site.clock()])
		return false
	_left -= 1
	var speed := minf(sqrt(2.0 * maxf(energy, need * 0.5) / debris.mass) * BURSTS, PARTS_AT)
	_site.wake(debris)
	var pieces := structure.pieces()
	var alone: Array[PackedInt32Array] = []
	for piece in range(parts.x, parts.x + parts.y):
		pieces.blueprint.need_shape(piece)
		var way := debris.now * (pieces.center[piece] - debris.origin) - point
		pieces.kicks[piece] = way.normalized() * speed
		alone.append(PackedInt32Array([piece]))
	_site.canvas.break_up(structure, shard, parts.x, parts.x + parts.y)
	_site.fx.snap(material, debris.now.origin, debris.volume)
	structure.group[shard] = -1
	var rest := energy * (1.0 - 1.0 / maxf(debris.worn, 1.0))
	for made in _site.break_into(debris, pieces, alone):
		hit(made, point, rest * made.mass / debris.mass)
	return true


## What rides on a shard that broke goes on with the nearest of its pieces. Returns whether it can.
func follow(rider: Dictionary) -> bool:
	var structure: Structure = rider.structure
	var shard: int = rider.shard
	var first := structure.blueprint.parts_first
	var pieces := structure.pieces()
	if first.is_empty() or pieces == null:
		return false
	var point: Vector3 = rider.get("point", structure.center[shard])
	var nearest := -1
	for piece in range(first[shard], first[shard + 1]):
		if nearest < 0 or _is_nearer(pieces, piece, nearest, point):
			nearest = piece
	if nearest < 0:
		return false
	rider.structure = pieces
	rider.shard = nearest
	return pieces.group[nearest] >= 0 or follow(rider)


func _is_nearer(pieces: Structure, a: int, b: int, point: Vector3) -> bool:
	return pieces.center[a].distance_squared_to(point) < pieces.center[b].distance_squared_to(point)


## First of the pieces it breaks into and how many there are.
func _parts(debris: Debris) -> Vector2i:
	var first := debris.structure.blueprint.parts_first
	if debris.shards.size() > 1 or first.is_empty():
		return Vector2i.ZERO
	var shard := debris.shards[0]
	return Vector2i(first[shard], first[shard + 1] - first[shard])
