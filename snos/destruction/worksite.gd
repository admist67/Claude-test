class_name Worksite
extends Demolition
## What tools do to buildings beyond a blow: the cut of a saw and the pull of a rope.

## A building was taken away without a trace.
signal cleared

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
const TOW_SPEED := 3.2
## What a loose thing starts with once the rope has moved it, metres per second.
const STARTS := 1.2
const TORN_SPEED := 5.0
## A rope that has nothing to pull any more.
const SLACK := -1.0
## What a blade throws off a board: metres per second along its way, upwards and to the side, and
## radians per second. Kilograms up to which a piece that cannot be cut is torn out whole.
const THROWS := 1.6
const LIFTS := 1.0
const TURNS := 3.4
## Tearing a board off its nails takes a blade this share of the joules that pulling it off does.
const TEARS := 0.25
const LIGHT := 4.0
## A bore comes so deep into a wall at once. A piece that it knocks out costs what holds it and so
## much more, which shakes the joints round the hole; one that lies already gets so many joules.
const DEEP := 0.5
const COSTS := 1.3
const NUDGES := 2500.0
const MEETS := 24

## What the modified hammer and breaker do.
var wrecking := Wrecking.new(self)
var tremor := Tremor.new(self)

## Joules spent on sawing pieces that have no joints left.
var _worn: Dictionary[int, float] = {}
## Trees that go over just now, by the shard at the top.
var _falling: Dictionary[int, Dictionary] = {}
## Building and element -> which way it is longest, in the building's own space.
var _grains: Dictionary[Vector2i, Vector3] = {}
var _fuel := Fuel.new(self)
var _boards := Boards.new()


func restore() -> void:
	super()
	_worn.clear()
	_falling.clear()
	_fuel.restore()
	_boards.clear()
	wrecking.clear()
	tremor.clear()


func _physics_process(delta: float) -> void:
	super(delta)
	_tilt_trees(delta)
	_fuel.tick(delta)
	for end in _boards.loose():
		if has(end):
			wake(end)


func add_building(building: String, place: Transform3D, paint := {}) -> Structure:
	var structure := super(building, place, paint)
	if structure.blueprint.fuel > 0.0:
		_fuel.add(structure)
	return structure


func explode(point: Vector3, energy: float, radius: float, push: float) -> void:
	super(point, energy, radius, push)
	_fuel.heat(point, radius)


## A barrel or the like is no part of a building. Returns whether such a thing was hit.
func dent(hit: Dictionary, energy: float, quiet := false) -> bool:
	var thing := hit.get("collider") as Thing
	if thing == null:
		return false
	if not quiet:
		fx.hit(thing.made_of, hit.position, hit.normal, energy)
	thing.hurt(energy)
	return true


## Something that debris may lie on has gone from here.
func disturb(box: AABB) -> void:
	_disturbed.append(box.grow(0.3))


## What a rope can hold on to, see haul(): a piece of a building, or a thing between them.
func grip(hit: Dictionary) -> Dictionary:
	var thing := hit.get("collider") as Thing
	return {"thing": thing, "point": thing.to_local(hit.position)} if thing else ride(hit)


func ride_transform(rider: Dictionary) -> Variant:
	if not rider.has("thing"):
		return super(rider)
	var held := is_instance_valid(rider.thing) and (rider.thing as Thing).collision_layer != 0
	return (rider.thing as Thing).global_transform if held else null


func strike(
	hit: Dictionary, direction: Vector3, energy: float, radius: float, push: float, quiet := false
) -> void:
	if not dent(hit, energy, quiet):
		super(hit, direction, energy, radius, push, quiet)


## What broke off this building, flying or lying.
func pieces_of(structure: Structure) -> Array[Debris]:
	var found: Array[Debris] = []
	for debris: Debris in _debris.values():
		if debris.structure.index == structure.index:
			found.append(debris)
	return found


## Takes a building away without a trace, as if it had never stood here.
func clear_away(structure: Structure) -> void:
	for shard in structure.center.size():
		if structure.graph.standing[shard]:
			structure.stand_down(shard)
			_forget(structure, shard)
	structure.needs_solve = false
	_fuel.forget(structure)
	cleared.emit()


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
func saw(hit: Dictionary, across: Vector3, energy: float, shaken := SHAKEN) -> void:
	_part(hit, across, energy * (1.0 - shaken), energy * shaken)


## A blade flies through. A board is two afterwards, of anything thicker what stands on both sides of
## the cut comes apart. Returns the joules it has left. `hit.held` tells that nothing came off, so it
## can only stay in its notch; `hit.made` lists the bodies that are new in its way.
func slice(hit: Dictionary, across: Vector3, energy: float) -> float:
	hit.made = []
	var spot := ride(hit)
	hit.held = not spot.is_empty()
	if spot.is_empty():
		return energy
	if _boards.find(spot.structure, spot.shard):
		return _slice_board(hit, spot, energy)
	var left := _part(hit, across, energy, -1.0)
	if hit.held:
		hit.held = not _goes_deeper(hit, spot)
	return _knock_out(hit, spot, left) if hit.held else left


## Whether the cut is open here, but there is more of the same trunk or beam behind.
func _goes_deeper(hit: Dictionary, spot: Dictionary) -> bool:
	var structure: Structure = spot.structure
	var shard: int = spot.shard
	var plan := structure.blueprint
	var graph := structure.graph
	var is_open := false
	for link in range(graph.first[shard], graph.first[shard + 1]):
		if graph.bond_health[graph.link_bonds[link]] <= 0.0:
			is_open = is_open or plan.element[graph.links[link]] == plan.element[shard]
	if not is_open:
		return false
	var way: Vector3 = hit.way
	var query := PhysicsRayQueryParameters3D.create(
		hit.position, hit.position + way * CUT, Structure.LAYER | BIG_LAYER, [hit.rid]
	)
	var next := get_world_3d().direct_space_state.intersect_ray(query)
	if next.is_empty():
		return false
	var behind := ride(next)
	return (
		behind.get("structure") == structure and plan.element[behind.shard] == plan.element[shard]
	)


## A small thing that cannot be cut comes out whole, if that takes no more than the blade has.
func _knock_out(hit: Dictionary, spot: Dictionary, energy: float) -> float:
	var structure: Structure = spot.structure
	var shard: int = spot.shard
	if structure.group[shard] != 0 or structure.graph.mass[shard] > LIGHT:
		return energy  # what has fallen already holds on to nothing
	var need := structure.grip_of(shard) * Tuning.value("strength")
	if need > energy:
		return energy
	hit.held = false
	_cut_loose(structure, shard)
	structure.kicks[shard] = (hit.way as Vector3) * THROWS + Vector3.UP * LIFTS
	_let_go(structure, PackedInt32Array([shard]), true)
	structure.hit_at(hit.position, _clock)
	return energy - need


## The end above the cut flies off, that below it stays on its nails. An end without any always goes,
## and of a board that lies level the one that has less to hold it.
func _slice_board(hit: Dictionary, spot: Dictionary, energy: float) -> float:
	var structure: Structure = spot.structure
	var shard: int = spot.shard
	var board := _boards.find(structure, shard)
	var debris: Debris = _debris.get(structure.group[shard])
	var at := board.at(structure.place_back * (spot.point as Vector3))
	var nails: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array()]
	var grip := PackedFloat32Array([0.0, 0.0])
	_feel_nails(structure, shard, board, at, nails, grip)
	var upper_goes := nails[1].is_empty() or not nails[0].is_empty()
	if board.axis.y < 0.5 and not nails[0].is_empty() and not nails[1].is_empty():
		upper_goes = grip[1] <= grip[0]
	var need := grip[int(upper_goes)] * TEARS
	need += board.section * structure.material_of(shard).toughness
	need *= Tuning.value("strength")
	if need > energy:
		return energy
	hit.held = false
	if debris and debris.shards.size() > 1:  # falls with others: out of there it comes in one piece
		_cut_loose(structure, shard)
		fall_apart(debris)
		return energy - need
	if debris == null:
		_cut_loose(structure, shard)
		_open_element(structure, structure.blueprint.element[shard])
		structure.stand_down(shard)
		structure.wound_at([structure.center[shard]], _clock)
		structure.hit_at(spot.point, _clock)
		_disturbed.append(AABB(structure.center[shard], Vector3.ZERO).grow(0.3))
	structure.group[shard] = -1
	var spare := canvas.spare(structure, shard)
	var made := _boards.cut(structure, shard, at, upper_goes, spare)
	var ends := structure if structure.idents else structure.ends
	var push := _boards.push_of(structure, shard, debris, hit.way)
	if made.y >= 0:
		ends.kicks[made.y] = push * THROWS + Vector3.UP * LIFTS
	else:
		fx.crumble(structure.material_of(shard), hit.position, push * 2.0, board.section * 0.2)
	var bodies: Array[Debris] = []
	for number in [made.x, made.y]:
		if number >= 0:
			bodies.append(_launch(ends, PackedInt32Array([number]), debris, Vector3.ZERO))
	var held := debris.nails if debris else PackedInt32Array()
	if debris:
		_remove(debris, false)
	for body in bodies:
		if body:
			hit.made.append(body.body)
			_slip_past(body, structure, nails)
	if bodies[0] and not nails[int(not upper_goes)].is_empty():
		_nail(bodies[0], structure, nails[int(not upper_goes)])
	elif bodies[0] and held:  # an end that was nailed is cut once more
		_nail(bodies[0], debris.nailed_to, held)
	if bodies.size() > 1 and bodies[1]:
		var turning := push.cross(Vector3.UP) * TURNS * randf_range(0.6, 1.4)
		PhysicsServer3D.body_set_state(
			bodies[1].body, PhysicsServer3D.BODY_STATE_ANGULAR_VELOCITY, turning
		)
	return energy - need


## Something narrow and strong goes through: what the ray met comes out, and so does whatever has its
## middle no farther than `wide` from the way. The wall round the hole stays. What flies out gets what
## `mass` kilograms at this velocity can give it. Returns the joules left, or less than nothing if
## the wall has held; `hit.weighs` tells how much came out.
func bore(hit: Dictionary, velocity: Vector3, mass: float, wide: float, energy: float) -> float:
	var way := velocity.normalized()
	var tube := CylinderShape3D.new()
	tube.radius = wide
	tube.height = DEEP
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = tube
	query.collision_mask = Structure.LAYER | BIG_LAYER
	var side := way.cross(Vector3.UP if absf(way.y) < 0.9 else Vector3.RIGHT).normalized()
	query.transform = Transform3D(
		Basis(side, way, side.cross(way)), hit.position + way * DEEP * 0.5
	)
	var parts := get_world_3d().direct_space_state.intersect_shape(query, MEETS)
	hit.weighs = 0.0
	var left := _knock(hit, hit.position, velocity, mass, energy)
	if left < 0.0:
		return left
	for part in parts:
		if part.rid == hit.rid:
			continue
		part.position = hit.position
		var spot := ride(part)
		if spot.is_empty():
			continue
		var from: Vector3 = _middle_of(spot) - hit.position
		if from.cross(way).length() > wide:
			continue
		part.normal = hit.normal
		var rest := _knock(part, hit.position + way * from.dot(way), velocity, mass, left)
		hit.weighs += part.get("weighs", 0.0)
		left = maxf(rest, left * 0.5) if rest < 0.0 else rest
	return left


func _middle_of(spot: Dictionary) -> Vector3:
	var frame: Variant = ride_transform(spot)
	var home: Vector3 = spot.structure.center[spot.shard]
	return (frame as Transform3D) * home if frame != null else home


## Knocks one piece out. Less than nothing is left if it stays where it is.
func _knock(part: Dictionary, at: Vector3, velocity: Vector3, mass: float, energy: float) -> float:
	var spot := ride(part)
	if spot.is_empty():
		return -1.0
	var structure: Structure = spot.structure
	part.position = at
	if structure.group[spot.shard] != 0:
		pierce(part, velocity, mass, minf(energy, NUDGES))
		return maxf(energy - NUDGES, 0.0)
	var need := structure.grip_of(spot.shard) * Tuning.value("strength") * COSTS + 1.0
	part.weighs = structure.graph.mass[spot.shard]
	pierce(part, velocity, mass, minf(energy, need))
	return energy - need


## Rests where it is until its nails let go.
func _nail(end: Debris, to: Structure, nails: PackedInt32Array) -> void:
	end.nailed_to = to
	end.nails = nails
	_boards.hold(end)
	end.frozen = true
	end.velocity = Vector3.ZERO
	end.footprint = AABB(end.now.origin, Vector3.ZERO).grow(end.reach)
	_moving.erase(end.id)
	_lying.add(end)
	PhysicsServer3D.body_set_mode(end.body, PhysicsServer3D.BODY_MODE_STATIC)


## An end does not hang on the battens that it was nailed to.
func _slip_past(end: Debris, structure: Structure, nails: Array[PackedInt32Array]) -> void:
	for side in nails:
		for shard in side:
			if shard >= 0 and structure.bodies:
				PhysicsServer3D.body_add_collision_exception(end.body, structure.bodies[shard])


## What holds the two ends of a board, joules and shards: below the cut and above it. -1 is the
## ground.
func _feel_nails(
	structure: Structure,
	shard: int,
	board: Boards.Board,
	at: float,
	nails: Array[PackedInt32Array],
	grip: PackedFloat32Array
) -> void:
	var graph := structure.graph
	var owner := structure.group[shard]
	for link in range(graph.first[shard], graph.first[shard + 1]):
		var bond := graph.link_bonds[link]
		if graph.bond_health[bond] <= 0.0 or structure.group[graph.links[link]] != owner:
			continue
		var point := structure.place_back * structure.bond_middle[bond]
		var side := int(point.dot(board.axis) > at)
		nails[side].append(graph.links[link])
		grip[side] += structure.bond_toughness(bond) * graph.bond_health[bond]
	if owner == 0 and graph.root_health[shard] > 0.0 and not structure.blueprint.loose:
		nails[0].append(-1)
		grip[0] += structure.root_toughness(shard) * graph.root_health[shard]


## Joules for the joints in the plane of a cut and for shaking those around it; what the cut leaves
## shakes too. Less than nothing for shaking: a clean cut, after which `hit.held` tells whether
## everything still holds together.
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
			hit.held = has(debris)
			return maxf(energy - worn, 0.0)
	var broken := 0
	var left := energy
	var cut := PackedInt32Array([spot.shard])
	for bond in _cut_through(structure, spot.shard, spot.point, across):
		left = _spend(structure, bond, left)
		if left <= 0.0:
			break
		broken += 1
		if bond >= 0:
			cut.append_array([structure.blueprint.bond_a[bond], structure.blueprint.bond_b[bond]])
	if owner == 0 and broken > 0:
		_fell(structure, spot.point, hit.way)
	left = maxf(left, 0.0)
	if shaking >= 0.0:
		broken += _hurt(structure, spot.shard, spot.point, shaking + left, 0.3)
	if owner == 0:
		structure.hit_at(spot.point, _clock)
		hit.held = shaking >= 0.0 or broken == 0 or not _hangs_free(structure, cut)
	if debris:
		hit.held = broken == 0 or not fall_apart(debris)
	return left


## Whether one of these shards has no way to the ground any more.
func _hangs_free(structure: Structure, shards: PackedInt32Array) -> bool:
	var graph := structure.graph
	var seen: Dictionary[int, int] = {}  # shard -> from where it was reached
	for start in shards:
		if seen.has(start) or not graph.standing[start]:
			continue
		seen[start] = start
		var open := PackedInt32Array([start])
		var is_free := true
		while is_free and not open.is_empty():
			var shard := open[-1]
			open.remove_at(open.size() - 1)
			is_free = graph.root_health[shard] <= 0.0
			var lowest := INF  # goes down first: most ways to the ground are short
			for link in range(graph.first[shard], graph.first[shard + 1]):
				var other := graph.links[link]
				if graph.bond_health[graph.link_bonds[link]] <= 0.0:
					continue
				if seen.has(other):  # the others all had a way
					is_free = is_free and seen[other] == start
					continue
				seen[other] = start
				var height := structure.center[other].y
				if height < lowest:
					open.append(other)
					lowest = height
				else:
					open.insert(open.size() - 1, other)
		if is_free:
			return true
	return false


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
		debris.let_fall()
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
	if rider.has("thing"):
		return _tow(rider.thing, at, way * to.distance_to(at), delta)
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


## The same for a thing: slower, it is wanted in one piece.
func _tow(thing: Thing, at: Vector3, way: Vector3, delta: float) -> float:
	thing.sleeping = false
	var ahead := way.normalized()
	var wanted := TOW_SPEED * clampf(way.length() / 4.0, 0.35, 1.0)
	var pace := thing.linear_velocity.dot(ahead)
	var push := clampf((wanted - pace) * thing.mass, 0.0, PULL * delta)
	var lift := Vector3.UP * minf(push * 0.35, thing.mass * 9.8 * delta * 0.7)
	thing.apply_impulse(ahead * push + lift, at - thing.global_position)
	return 1.0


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
	return _piece_round(structure, start, point, PIECE)


## What holds together with a shard no farther than `reach` from a point.
func _piece_round(
	structure: Structure, start: int, point: Vector3, reach: float
) -> PackedInt32Array:
	var graph := structure.graph
	var owner := structure.group[start]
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
				and structure.center[other].distance_to(point) < reach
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
