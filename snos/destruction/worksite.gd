class_name Worksite
extends Demolition
## What tools do to buildings beyond a blow: the cut of a saw and the pull of a rope.

## Share of the saw's work that shakes the joints round the cut instead of cutting.
const SHAKEN := 0.25
## Metres of the bar that are in the wood.
const CUT := 0.5
## Sawdust is all that is left of pieces up to this volume, and at most so many joules it takes.
const SAWN_AWAY := 0.03
const SAWN_COST := 800.0
## How fast a felled tree starts to go over, radians a second.
const TIPS := 0.25
## Metres from the middle of the trunk to the wood that is left, how far the trunk leans when that
## tears, and the seconds after which a tree that got stuck is let be.
const HINGE := 0.12
const LEANS := 0.6
const GOES_OVER := 5.0
## What reaches farther than this share of its height does not go over that way.
const SPREADS := 0.8
## Metres round the hook that are torn out together.
const PIECE := 0.75
## A thing of so few shards is pulled over whole, roots and all, if that takes no more joules.
const SLIGHT := 80
const ROOTED := 9000.0
## Newtons in the rope, and how fast it is wound up.
const PULL := 14000.0
const HAUL_SPEED := 7.0
## What a loose thing starts with once the rope has moved it, metres per second.
const STARTS := 1.2
const TORN_SPEED := 5.0
## A rope that has nothing to pull any more.
const SLACK := -1.0

## Joules spent on sawing pieces that have no joints left.
var _worn: Dictionary[int, float] = {}
## Trees that go over just now, by the shard at the top.
var _falling: Dictionary[int, Dictionary] = {}
## Building and element -> which way it is longest, in the building's own space.
var _grains: Dictionary[Vector2i, Vector3] = {}
var _fuel := Fuel.new(self)


func restore() -> void:
	super()
	_worn.clear()
	_falling.clear()
	_fuel.restore()


func _physics_process(delta: float) -> void:
	super(delta)
	_tilt_trees(delta)
	_fuel.tick(delta)


func add_building(building: String, place: Transform3D, paint := {}) -> Structure:
	var structure := super(building, place, paint)
	if structure.blueprint.fuel > 0.0:
		_fuel.add(structure)
	return structure


func explode(point: Vector3, energy: float, radius: float, push: float) -> void:
	super(point, energy, radius, push)
	_fuel.heat(point, radius)


## A barrel that the player has put here is no part of a building. Returns whether that was hit.
func dent(hit: Dictionary, energy: float, quiet := false) -> bool:
	var keg := hit.get("collider") as Keg
	if keg == null:
		return false
	if not quiet:
		fx.hit(Keg.STEEL, hit.position, hit.normal, energy)
	keg.hurt(energy)
	return true


func strike(
	hit: Dictionary, direction: Vector3, energy: float, radius: float, push: float, quiet := false
) -> void:
	if not dent(hit, energy, quiet):
		super(hit, direction, energy, radius, push, quiet)


## Things that burn and have not blown up yet.
func burning() -> int:
	return _fuel.burning()


## What the ray met is made of; null for the ground.
func material_at(hit: Dictionary) -> DestructMaterial:
	var spot := ride(hit)
	return (spot.structure as Structure).material_of(spot.shard) if spot else null


## Which way the board, log or trunk runs that the ray met. Zero if it is as long as it is wide.
func grain_at(hit: Dictionary) -> Vector3:
	var spot := ride(hit)
	if spot.is_empty():
		return Vector3.ZERO
	var structure: Structure = spot.structure
	var key := Vector2i(structure.index, structure.blueprint.element[spot.shard])
	if not _grains.has(key):
		_grains[key] = _grain(structure.blueprint, key.y)
	var way := structure.place.basis * _grains[key]
	var frame: Variant = ride_transform(spot)
	return (frame as Transform3D).basis * way if frame != null else way


func _grain(plan: Blueprint, element: int) -> Vector3:
	var box := AABB()
	for shard in plan.shard_count:
		if plan.element[shard] != element:
			continue
		if not box.has_surface():
			box = AABB(plan.center[shard], Vector3.ONE * 0.001)
		for corner in range(plan.hull_first[shard], plan.hull_first[shard + 1]):
			box = box.expand(plan.center[shard] + plan.hull[corner])
	var long := box.get_longest_axis_index()
	var wide := maxf(box.size[(long + 1) % 3], box.size[(long + 2) % 3])
	return box.get_longest_axis() if box.size[long] > maxf(1.6 * wide, 0.25) else Vector3.ZERO


## The chain of a saw works in the plane that `across` is square to. Joints between the two sides
## of the cut go first, so a trunk falls whole and leaves a stump.
func saw(hit: Dictionary, across: Vector3, energy: float) -> void:
	_part(hit, across, energy * (1.0 - SHAKEN), energy * SHAKEN)


## A blade flies through: only what stands on both sides of its cut comes apart. Returns the joules
## it has left, nothing if a joint has held it.
func slice(hit: Dictionary, across: Vector3, energy: float) -> float:
	return _part(hit, across, energy, -1.0)


## Joules for the joints in the plane of a cut and for shaking those around it; what the cut leaves
## shakes too. Less than nothing for shaking: a clean cut.
func _part(hit: Dictionary, across: Vector3, energy: float, shaking: float) -> float:
	var spot := ride(hit)
	if spot.is_empty():
		return energy
	var structure: Structure = spot.structure
	var owner := structure.group[spot.shard]
	if owner < 0:
		return energy
	var debris: Debris = _debris.get(owner)
	if debris:
		across = debris.now.basis.inverse() * across
		wake(debris)
		if debris.shards.size() == 1:
			var worn := energy + shaking if shaking >= 0.0 else minf(energy, SAWN_COST)
			_wear(debris, hit.position, worn)
			return maxf(energy - worn, 0.0)
	var broken := 0
	var left := energy
	for bond in _cut_through(structure, spot.shard, spot.point, across):
		left = _spend(structure, bond, left)
		if left <= 0.0:
			break
		broken += 1
	if owner == 0 and broken > 0:
		_fell(structure, spot.point, hit.way)
	left = maxf(left, 0.0)
	if shaking >= 0.0:
		broken += _hurt(structure, spot.shard, spot.point, shaking + left, 0.3)
	if owner == 0:
		structure.hit_at(spot.point, _clock)
	if debris and broken > 0:
		fall_apart(debris)
	return left


## What stood on the cut goes over, away from the one who saws.
func _fell(structure: Structure, cut: Vector3, way: Vector3) -> void:
	structure.needs_solve = true
	structure.wound_at([cut], _clock)
	if structure.blueprint.shard_count > SLIGHT:
		return
	var top := -1
	var away := Vector3(way.x, 0, way.z).normalized()
	var aside := away.cross(Vector3.UP) * (1.0 if randf() < 0.5 else -1.0)
	var ahead := 0.0
	var wide := 0.0
	for shard in structure.center.size():
		if structure.graph.standing[shard] and structure.center[shard].y > cut.y:
			var from := structure.center[shard] - cut
			ahead = maxf(ahead, from.dot(away))
			wide = maxf(wide, absf(from.dot(aside)))
			if top < 0 or structure.center[shard].y > structure.center[top].y:
				top = shard
	if top < 0:
		return
	var reach := (structure.center[top].y - cut.y) * SPREADS
	if ahead > reach:  # a fence sawn along its length goes over to the side
		if wide > reach:
			return
		away = aside
	_falling[structure.shard_ident + top] = {
		"rider": {"structure": structure, "shard": top},
		"hinge": cut + away * HINGE,
		"axis": Vector3.UP.cross(away),
		"speed": TIPS,
		"left": GOES_OVER
	}


## A strip of wood on the far side of the cut holds the trunk like a hinge until it leans so far
## that it falls by itself. Without it a tree would go on standing on its flat stump.
func _tilt_trees(delta: float) -> void:
	var pushed: Dictionary[int, bool] = {}
	for index: int in _falling.keys():
		var tree := _falling[index]
		tree.left -= delta
		var frame: Variant = ride_transform(tree.rider)
		var owner: int = tree.rider.structure.group[tree.rider.shard]
		if frame == null or tree.left <= 0.0:
			_falling.erase(index)
			continue
		if owner == 0:  # still held somewhere, or about to get its body
			continue
		var debris := _debris[owner]
		var lean := debris.now.basis.y.angle_to(Vector3.UP)
		if lean > LEANS or debris.frozen or pushed.has(owner):
			_falling.erase(index)
			continue
		pushed[owner] = true
		var arm: Vector3 = debris.now.origin - tree.hinge
		tree.speed += 9.8 * sin(lean) / maxf(arm.length(), 1.0) * delta
		var turning: Vector3 = tree.axis * tree.speed
		PhysicsServer3D.body_set_state(
			debris.body, PhysicsServer3D.BODY_STATE_ANGULAR_VELOCITY, turning
		)
		PhysicsServer3D.body_set_state(
			debris.body, PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY, turning.cross(arm)
		)


## A rope with a hook on it pulls what it holds towards a point, `work` joules a second. Returns how
## near the piece is to coming out, 0 … 1, or SLACK when the hook holds nothing any more.
func haul(rider: Dictionary, to: Vector3, work: float, delta: float) -> float:
	var frame: Variant = ride_transform(rider)
	if frame == null:
		return SLACK
	var at: Vector3 = (frame as Transform3D) * (rider.point as Vector3)
	var way := (to - at).normalized()
	var structure: Structure = rider.structure
	var debris: Debris = _debris.get(structure.group[rider.shard])
	if debris == null and not structure.graph.standing[rider.shard]:
		return 1.0  # just torn out, gets its body in a moment
	rider.time = rider.get("time", 0.0) + delta
	if debris:
		if rider.get("slid", 0) != debris.id:
			rider.slid = debris.id
			debris.slip_out(way, SLIGHT)
		if _drag(debris, at, way, to.distance_to(at), delta) or debris.shards.size() == 1:
			rider.work = 0.0
			return 1.0
	elif structure.blueprint.loose:
		var speed := minf(PULL * rider.time / structure.total_mass, 3.0)
		if speed >= STARTS:
			_topple(structure, at, (way + Vector3.UP * 0.25) * speed)
		return speed / STARTS
	var piece := _round_hook(structure, rider)
	var held := _held_by(structure, piece)
	var need: float = held.need * Tuning.value("strength")
	rider.work = rider.get("work", 0.0) + work * delta
	if rider.work < need:
		return rider.work / need
	if debris and held.bonds.is_empty():
		return 1.0
	rider.work = 0.0
	_tear_out(structure, piece, held.bonds, way, at)
	if debris:
		fall_apart(debris)
	return 1.0


## Shows that a rope is about to win: cracks, dust and creaking round the hook.
func groan(rider: Dictionary) -> void:
	var structure: Structure = rider.structure
	var frame: Variant = ride_transform(rider)
	if frame == null:
		return
	_open_element(structure, structure.blueprint.element[rider.shard])
	fx.strain(structure.material_of(rider.shard), (frame as Transform3D) * rider.point, true)


## Joints between the two sides of a cut, the nearest first; -1 - n is the hold of shard n in the
## ground.
func _cut_through(
	structure: Structure, start: int, point: Vector3, across: Vector3
) -> PackedInt32Array:
	var graph := structure.graph
	var owner := structure.group[start]
	var far: Dictionary[int, float] = {}
	var near := PackedInt32Array([start])
	for link in range(graph.first[start], graph.first[start + 1]):
		var other := graph.links[link]
		if structure.group[other] == owner and structure.center[other].distance_to(point) < CUT:
			near.append(other)
	for shard in near:
		var side := (structure.center[shard] - point).dot(across)
		var below := false
		for link in range(graph.first[shard], graph.first[shard + 1]):
			var bond := graph.link_bonds[link]
			if graph.bond_health[bond] <= 0.0 or structure.group[graph.links[link]] != owner:
				continue
			if (structure.center[graph.links[link]] - point).dot(across) * side >= 0.0:
				continue
			below = true
			if shard == start or structure.bond_middle[bond].distance_to(point) < CUT:
				far[bond] = structure.bond_middle[bond].distance_to(point)
		if owner == 0 and graph.root_health[shard] > 0.0 and not below:
			if absf(across.y) > 0.6 and structure.center[shard].y > point.y:
				far[-1 - shard] = structure.center[shard].y
	var bonds := far.keys()
	bonds.sort_custom(func(a: int, b: int) -> bool: return far[a] < far[b])
	return PackedInt32Array(bonds)


## Puts energy into one joint. Returns what is left, or nothing if the joint has held.
func _spend(structure: Structure, bond: int, energy: float) -> float:
	var graph := structure.graph
	var rooted := bond < 0
	var at := -1 - bond if rooted else bond
	var health := graph.root_health if rooted else graph.bond_health
	var sound := structure.root_toughness(at) if rooted else structure.bond_toughness(at)
	var need := maxf(sound * Tuning.value("strength") * health[at], 0.001)
	var left := 0.0 if energy >= need else health[at] * (1.0 - energy / need)
	if rooted:
		graph.root_health[at] = left
	else:
		graph.bond_health[at] = left
		if left <= 0.0:
			show_damage(structure, at, 1.0)
	return energy - need


func _wear(debris: Debris, at: Vector3, energy: float) -> void:
	var material := debris.structure.material_of(debris.shards[0])
	if debris.volume > SAWN_AWAY:
		_splinters.hit(debris, at, energy, 0.0)
		return
	_worn[debris.id] = _worn.get(debris.id, 0.0) + energy
	if _worn[debris.id] > minf(material.crumble * debris.volume, SAWN_COST):
		_worn.erase(debris.id)
		_crumble(debris.structure, debris.shards[0], debris.now.origin, debris.velocity)
		_remove(debris)


## Pulls a piece that already lies or flies. Returns false if the rope cannot move it.
func _drag(debris: Debris, at: Vector3, way: Vector3, distance: float, delta: float) -> bool:
	wake(debris)
	var pace := debris.velocity.dot(way)
	var wanted := HAUL_SPEED * clampf(distance / 4.0, 0.35, 1.0)
	var push := clampf((wanted - pace) * debris.mass, 0.0, PULL * delta)
	# The hook sits high on the rope, so a heavy end is lifted over what lies in its way.
	var lift := Vector3.UP * minf(push * 0.35, debris.mass * 9.8 * delta * 0.7)
	PhysicsServer3D.body_apply_impulse(debris.body, way * push + lift, at - debris.now.origin)
	return pace > 0.5


## The shards that come out together with the hook.
func _round_hook(structure: Structure, rider: Dictionary) -> PackedInt32Array:
	var start: int = rider.shard
	var point: Vector3 = rider.point
	var owner := structure.group[start]
	if owner == 0 and structure.blueprint.shard_count <= SLIGHT:
		var all := PackedInt32Array()
		for part in structure.graph.split(_standing(structure)):
			if part.has(start):
				all = part
		if _held_by(structure, all).need < ROOTED:
			return all
	var graph := structure.graph
	var piece := PackedInt32Array([start])
	var seen: Dictionary[int, bool] = {start: true}
	var at := 0
	while at < piece.size():
		for link in range(graph.first[piece[at]], graph.first[piece[at] + 1]):
			var other := graph.links[link]
			if seen.has(other) or graph.bond_health[graph.link_bonds[link]] <= 0.0:
				continue
			seen[other] = true
			if (
				structure.group[other] == owner
				and (owner > 0 or graph.standing[other])
				and structure.center[other].distance_to(point) < PIECE
			):
				piece.append(other)
		at += 1
	return piece


func _standing(structure: Structure) -> PackedInt32Array:
	var all := PackedInt32Array()
	for shard in structure.center.size():
		if structure.graph.standing[shard]:
			all.append(shard)
	return all


## The joints that hold a piece in its building and the joules it takes to break them all.
func _held_by(structure: Structure, piece: PackedInt32Array) -> Dictionary:
	var graph := structure.graph
	var bonds := PackedInt32Array()
	var need := 0.0
	var inside: Dictionary[int, bool] = {}
	for shard in piece:
		inside[shard] = true
	for shard in piece:
		if structure.group[shard] == 0:
			need += structure.root_toughness(shard) * graph.root_health[shard]
		for link in range(graph.first[shard], graph.first[shard + 1]):
			var bond := graph.link_bonds[link]
			if graph.bond_health[bond] > 0.0 and not inside.has(graph.links[link]):
				bonds.append(bond)
				need += structure.bond_toughness(bond) * graph.bond_health[bond]
	return {"bonds": bonds, "need": need}


func _tear_out(
	structure: Structure,
	piece: PackedInt32Array,
	bonds: PackedInt32Array,
	way: Vector3,
	at: Vector3
) -> void:
	for bond in bonds:
		structure.graph.bond_health[bond] = 0.0
		show_damage(structure, bond, 1.0)
	var material := structure.material_of(piece[0])
	fx.give_way(material, at, 0.3)
	fx.dust(material, at, way * 2.0, 0.9, 4)
	if structure.group[piece[0]] != 0:
		return
	var mass := 0.0
	var top := 0.5
	for shard in piece:
		structure.graph.root_health[shard] = 0.0
		mass += structure.graph.mass[shard]
		top = maxf(top, structure.center[shard].y)
	var whole := piece.size() == _standing(structure).size()
	var speed := clampf(900.0 / mass, 1.3, 2.4 if whole else TORN_SPEED)
	for shard in piece:
		# What stood on its own goes over, a piece of a wall flies out.
		var share := structure.center[shard].y / top * 1.6 if whole else 1.0
		structure.kicks[shard] = (way * share + Vector3.UP * (0.0 if whole else 0.15)) * speed
	structure.needs_solve = true
	fx.shaken.emit(at, clampf(mass / 1500.0, 0.08, 0.35))
	_let_go(structure, piece, true)
	structure.hit_at(at, _clock)


func _hurt(structure: Structure, start: int, point: Vector3, energy: float, radius: float) -> int:
	var broken := super(structure, start, point, energy, radius)
	if structure.blueprint.fuel > 0.0:
		_fuel.hurt(structure, energy, broken > 0)
	return broken
