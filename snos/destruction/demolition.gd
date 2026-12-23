class_name Demolition
extends Node3D
## Everything that breaks. All damage comes in through strike() and explode(); falling debris hits
## what it lands on the same way. Collapses are never scripted: they follow from lost support.

const BIG_LAYER := 4
const SMALL_LAYER := 8
const GROUND_LAYER := 1
const PLAYER_LAYER := 16
## Shards below this volume do not touch the player or each other.
const SMALL_VOLUME := 0.0035
const GRAVITY := Vector3(0, -9.8, 0)
const NOTICED_IMPACT := 1.4
const IMPACTS_PER_TICK := 8
const SPAWNS_PER_TICK := 24
const SHARDS_PER_TICK := 140
const SHAPES_PER_BODY := 180
const CONTACTS := 4
const RESERVED_SLOTS := 60
## Chunks from this many shards on are checked as a whole when they hit something.
const CHUNK := 14
## Seconds a landing chunk takes to brake: shorter means harder.
const BRAKING := 0.04
## Debris slower than this for a while is put to rest.
const STILL_SPEED := 0.12
const STILL_TIME := 0.7
## Debris from this mass on presses on what still stands under it.
const HEAVY := 30.0
const WEIGHING := 0.25
const BURST_SPEED := 1.8
## A blow goes first into the joints of the shard it lands on.
const STRUCK_SHARE := 5.0

var structures: Array[Structure] = []
## Milliseconds the last support calculation took.
var solve_ms := 0.0
var fallen_in_a_row := 0

var _debris: Dictionary[int, Debris] = {}
var _debris_of: Dictionary[RID, Debris] = {}
var _shard_of: Dictionary[RID, Vector2i] = {}
var _moving: Dictionary[int, Debris] = {}
var _impacts: Array[Dictionary] = []
var _pending: Array[Dictionary] = []
## Boxes where support has just gone: debris that rests there must wake up.
var _disturbed: Array[AABB] = []
var _settled: Array[int] = []
var _next_id := 1
var _clock := 0.0
var _solve_turn := 0

@onready var fx: Fx = $Fx
@onready var _canvas: ShardCanvas = $Canvas


func add_building(building: String, place: Transform3D) -> Structure:
	var structure := Structure.new(building, place, get_world_3d().space)
	structure.index = structures.size()
	structures.append(structure)
	_canvas.add(structure, place)
	for shard in structure.bodies.size():
		_shard_of[structure.bodies[shard]] = Vector2i(structure.index, shard)
	return structure


## One blow. `hit` is what a ray query returned.
func strike(hit: Dictionary, direction: Vector3, energy: float, radius: float, push: float) -> void:
	var body: RID = hit.rid
	if _shard_of.has(body):
		var at := _shard_of[body]
		var structure := structures[at.x]
		_kick_around(structure, at.y, hit.position, direction * push, radius)
		_hurt(structure, at.y, hit.position, energy, radius)
		fx.hit(structure.material_of(at.y), hit.position, hit.normal, energy)
	elif _debris_of.has(body):
		var debris := _debris_of[body]
		var shard := debris.shape_shards[clampi(hit.shape, 0, debris.shape_shards.size() - 1)]
		fx.hit(debris.structure.material_of(shard), hit.position, hit.normal, energy)
		_wake(debris)
		var speed := minf(push, energy * 0.35 / maxf(debris.mass, 1.0))
		PhysicsServer3D.body_apply_impulse(
			body, direction * speed * debris.mass, hit.position - debris.now.origin
		)
		_hurt_debris(debris, shard, hit.position, energy, radius)


func explode(point: Vector3, energy: float, radius: float, push: float) -> void:
	fx.explosion(point, radius)
	for structure in structures:
		_blast_structure(structure, point, energy, radius, push)
	for debris: Debris in _debris.values():
		var away := debris.now.origin - point
		var distance := away.length()
		if distance > radius * 1.6:
			continue
		var share := pow(1.0 - distance / (radius * 1.6), 2.0)
		_wake(debris)
		var speed := push * share * minf(1.0, 60.0 / debris.mass + 0.15)
		var up := Vector3.UP * speed * 0.3
		PhysicsServer3D.body_apply_central_impulse(
			debris.body, (away.normalized() * speed + up) * debris.mass
		)
		if share > 0.15:
			_queue_impact(debris, -1, point, energy * share * 0.25, Vector3.ZERO, RID(), [], 0.0)


## The whole map as new, at once.
func restore() -> void:
	for debris: Debris in _debris.values():
		PhysicsServer3D.free_rid(debris.body)
	_debris.clear()
	_debris_of.clear()
	_moving.clear()
	_impacts.clear()
	_pending.clear()
	_disturbed.clear()
	_settled.clear()
	for structure in structures:
		structure.restore()
	_canvas.restore()
	fx.restore()
	fallen_in_a_row = 0


## 0 … 1 by mass that no longer stands.
func destroyed() -> float:
	var total := 0.0
	var lost := 0.0
	for structure in structures:
		total += structure.total_mass
		lost += structure.lost_mass
	return lost / maxf(total, 1.0)


func moving_count() -> int:
	return _moving.size()


func debris_count() -> int:
	return _debris.size()


## What a point is stuck to, so that a charge can ride along with it.
func ride(hit: Dictionary) -> Dictionary:
	if _shard_of.has(hit.rid):
		var at := _shard_of[hit.rid]
		return {"structure": structures[at.x], "shard": at.y, "point": hit.position}
	if _debris_of.has(hit.rid):
		var debris := _debris_of[hit.rid]
		var shard := debris.shape_shards[clampi(hit.shape, 0, debris.shape_shards.size() - 1)]
		var home: Vector3 = debris.now.affine_inverse() * (hit.position as Vector3) + debris.origin
		return {"structure": debris.structure, "shard": shard, "point": home}
	return {}


## Where a rider is now. Returns null once its shard is gone.
func ride_transform(rider: Dictionary) -> Variant:
	var structure: Structure = rider.structure
	var owner := structure.group[rider.shard]
	if owner == 0:
		return Transform3D.IDENTITY
	if owner < 0 or not _debris.has(owner):
		return null
	var debris := _debris[owner]
	return debris.now * Transform3D(Basis.IDENTITY, -debris.origin)


func _exit_tree() -> void:
	restore()
	for structure in structures:
		structure.free_bodies()


func _physics_process(delta: float) -> void:
	_clock += delta
	for id: int in _moving.keys():
		var debris := _moving[id]
		if not debris.awake:  # fell asleep by itself
			_weigh(PhysicsServer3D.body_get_direct_state(debris.body), debris)
			_settled.append(id)
		debris.awake = false  # the physics server reports again if it still moves
	_take_impacts()
	_freeze_settled()
	_break_overloaded()
	_solve_next()
	_spawn_pending()
	_wake_disturbed()
	_keep_limits()


func _process(_delta: float) -> void:
	var part := Engine.get_physics_interpolation_fraction()
	for debris: Debris in _moving.values():
		_draw(debris, part)
	_canvas.flush()


func _draw(debris: Debris, part: float) -> void:
	var at := debris.now if part >= 1.0 else debris.before.interpolate_with(debris.now, part)
	_canvas.place_slot(debris.slot, at.basis, at.origin - at.basis * debris.origin)


## The physics server calls this every tick for every body that is awake.
func _on_body_moved(state: PhysicsDirectBodyState3D, debris: Debris) -> void:
	if debris.frozen:
		return
	debris.before = debris.now
	debris.now = state.transform
	debris.awake = true
	debris.age += state.step
	_moving[debris.id] = debris
	var was := debris.velocity
	var velocity := state.linear_velocity
	debris.velocity = velocity
	if velocity.length_squared() < STILL_SPEED * STILL_SPEED and state.get_contact_count() > 0:
		debris.calm += state.step
		if debris.calm > STILL_TIME and not debris.frozen:
			_weigh(state, debris)
			_settled.append(debris.id)
	else:
		debris.calm = 0.0
	if not debris.moved_off and debris.now.origin.distance_squared_to(debris.rest) > 0.003:
		debris.moved_off = true
		_disturbed.append(
			debris.footprint.merge(AABB(debris.rest, Vector3.ZERO).grow(debris.reach))
		)
	if (
		debris.mass > HEAVY
		and state.get_contact_count() > 0
		and _clock - debris.weighed_at > WEIGHING
	):
		_weigh(state, debris)
	if state.get_contact_count() == 0 or debris.age < 0.04:
		return
	var change := velocity - was - GRAVITY * state.step
	if change.length_squared() < NOTICED_IMPACT * NOTICED_IMPACT:
		return
	var lost := 0.5 * debris.mass * (was.length_squared() - velocity.length_squared())
	if lost < 4.0:
		return
	var strongest := 0
	var feet := PackedInt32Array()
	for i in state.get_contact_count():
		feet.append(debris.shape_shards[state.get_contact_local_shape(i)])
		if (
			state.get_contact_impulse(i).length_squared()
			> state.get_contact_impulse(strongest).length_squared()
		):
			strongest = i
	_queue_impact(
		debris,
		state.get_contact_local_shape(strongest),
		state.get_contact_local_position(strongest),
		lost,
		was,
		state.get_contact_collider(strongest),
		feet,
		change.length()
	)


## Tells the standing shards under a piece how much of it they hold.
func _weigh(state: PhysicsDirectBodyState3D, debris: Debris) -> void:
	debris.weighed_at = _clock
	_lift(debris)
	debris.footprint = AABB(debris.now.origin, Vector3.ZERO).grow(debris.reach)
	if state.get_contact_count() == 0:
		return
	debris.footprint = AABB(state.get_contact_local_position(0), Vector3.ZERO)
	for i in state.get_contact_count():
		debris.footprint = debris.footprint.expand(state.get_contact_local_position(i))
	if debris.mass < HEAVY:
		return
	var total := 0.0
	for i in state.get_contact_count():
		total += state.get_contact_impulse(i).length()
	if total <= 0.0:
		return
	var feet := PackedInt32Array()
	for i in state.get_contact_count():
		var share := debris.mass * state.get_contact_impulse(i).length() / total
		if share <= 0.0:
			continue
		feet.append(debris.shape_shards[state.get_contact_local_shape(i)])
		var under := state.get_contact_collider(i)
		if _shard_of.has(under) and state.get_contact_local_normal(i).y > 0.3:
			var at := _shard_of[under]
			debris.resting[at] = debris.resting.get(at, 0.0) + share
			structures[at.x].graph.burden[at.y] += share
			structures[at.x].needs_solve = true
	debris.feet = feet


func _lift(debris: Debris) -> void:
	for at in debris.resting:
		var graph := structures[at.x].graph
		graph.burden[at.y] = maxf(graph.burden[at.y] - debris.resting[at], 0.0)
	debris.resting.clear()


## Debris that calmed down turns into a still body: one trembling brick would otherwise keep the
## whole heap awake. A chunk that rests on a few points may still be too heavy for itself.
func _freeze_settled() -> void:
	for id in _settled:
		if not _debris.has(id):
			continue
		var debris := _debris[id]
		if debris.shards.size() >= CHUNK and debris.mass > HEAVY:
			if _crush(debris, {"feet": debris.feet, "change": 0.0, "was": Vector3.ZERO}):
				continue
		debris.frozen = true
		debris.rest = debris.now.origin
		debris.before = debris.now
		_draw(debris, 1.0)
		_moving.erase(id)
		PhysicsServer3D.body_set_mode(debris.body, PhysicsServer3D.BODY_MODE_STATIC)
	_settled.clear()


func _queue_impact(
	debris: Debris,
	shape: int,
	point: Vector3,
	energy: float,
	was: Vector3,
	other: RID,
	feet: PackedInt32Array,
	change: float
) -> void:
	if _impacts.size() > 60 and energy < 2000.0:
		return
	_impacts.append(
		{
			"id": debris.id,
			"shape": shape,
			"point": point,
			"energy": energy,
			"was": was,
			"other": other,
			"feet": feet,
			"change": change
		}
	)


func _take_impacts() -> void:
	if _impacts.size() > IMPACTS_PER_TICK:
		_impacts.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.energy > b.energy)
	for n in mini(IMPACTS_PER_TICK, _impacts.size()):
		var impact: Dictionary = _impacts.pop_front()
		if _debris.has(impact.id):
			_take_impact(_debris[impact.id], impact)


func _take_impact(debris: Debris, impact: Dictionary) -> void:
	var energy: float = impact.energy * Tuning.value("impact")
	var point: Vector3 = impact.point
	var shard: int = debris.shape_shards[clampi(impact.shape, 0, debris.shape_shards.size() - 1)]
	if impact.shape < 0:
		shard = _nearest_shard(debris, point)
	var speed := (impact.was as Vector3).length()
	fx.land(debris.structure.material_of(shard), point, energy, speed, debris.volume)
	var radius := 0.35 + 0.35 * pow(debris.volume, 1.0 / 3.0) * minf(speed * 0.4 + 0.6, 2.5)
	if _shard_of.has(impact.other) and energy > 25.0:
		var at := _shard_of[impact.other]
		var structure := structures[at.x]
		var push := (impact.was as Vector3) * minf(0.5, debris.mass / 150.0)
		_kick_around(structure, at.y, point, push, radius)
		_hurt(structure, at.y, point, energy * 0.5, radius)
	elif _debris_of.has(impact.other):
		energy *= 0.6
		_push_frozen(_debris_of[impact.other], debris, impact)
	if debris.shards.size() >= CHUNK and _crush(debris, impact):
		return
	_hurt_debris(debris, shard, point, energy * 0.5, radius)


## A frozen piece does not give way by itself: pass it the push it should have felt.
func _push_frozen(lying: Debris, falling: Debris, impact: Dictionary) -> void:
	if not lying.frozen or impact.energy < 30.0 or falling.mass < lying.mass * 0.15:
		return
	_wake(lying)
	var push: Vector3 = impact.was * falling.mass * 0.4
	PhysicsServer3D.body_apply_impulse(
		lying.body, push.limit_length(lying.mass * 4.0), impact.point - lying.now.origin
	)


## A big chunk landed: joints that cannot stop the mass above them give way at once.
func _crush(debris: Debris, impact: Dictionary) -> bool:
	if _clock - debris.crushed_at < 0.12 or impact.feet.is_empty():
		return false
	debris.crushed_at = _clock
	var structure := debris.structure
	var load_factor: float = 1.0 + impact.change * Tuning.value("impact") / (BRAKING * 9.8)
	load_factor *= Tuning.value("weight") / Tuning.value("strength")
	structure.graph.solve_chunk(debris.shards, impact.feet, load_factor)
	if structure.graph.overloaded.is_empty():
		return false
	for bond in structure.graph.overloaded:
		structure.graph.bond_health[bond] = 0.0
		_show_damage(structure, bond, 1.0)
	# What is not stopped by its feet keeps most of its speed.
	debris.velocity = debris.velocity.lerp(impact.was, 0.6)
	return _fall_apart(debris)


func _nearest_shard(debris: Debris, point: Vector3) -> int:
	var home := debris.now.affine_inverse() * point + debris.origin
	var best := debris.shards[0]
	for shard in debris.shards:
		if (
			debris.structure.center[shard].distance_squared_to(home)
			< debris.structure.center[best].distance_squared_to(home)
		):
			best = shard
	return best


## Damage inside a flying group; it falls apart into what still holds together.
func _hurt_debris(debris: Debris, shard: int, point: Vector3, energy: float, radius: float) -> void:
	var structure := debris.structure
	if debris.shards.size() == 1:
		var material := structure.material_of(shard)
		var limit := material.crumble * debris.volume / maxf(Tuning.value("crumbs"), 0.01)
		if debris.volume < material.keep_volume and energy > limit * Tuning.value("strength"):
			_crumble(structure, shard, debris.now.origin, debris.velocity)
			_remove(debris)
		return
	var home := debris.now.affine_inverse() * point + debris.origin
	if _hurt(structure, shard, home, energy, radius) == 0:
		return
	_fall_apart(debris)


## Replaces debris by the groups that still hold together. Returns false if it is still one.
func _fall_apart(debris: Debris) -> bool:
	var structure := debris.structure
	var parts := _split(structure, debris.shards)
	if parts.size() < 2:
		return false
	var spin: Vector3 = PhysicsServer3D.body_get_state(
		debris.body, PhysicsServer3D.BODY_STATE_ANGULAR_VELOCITY
	)
	_remove(debris)
	for part in parts:
		_launch(structure, part, debris, spin)
	return true


## Spreads energy over the bonds around the point. Returns how many bonds broke.
func _hurt(structure: Structure, start: int, point: Vector3, energy: float, radius: float) -> int:
	var graph := structure.graph
	var plan := structure.blueprint
	radius = maxf(radius, structure.center[start].distance_to(point) + 0.05)
	var owner := structure.group[start]
	var seen: Dictionary[int, bool] = {start: true}
	var queue: Array[int] = [start]
	var weights: Dictionary[int, float] = {}
	var at := 0
	while at < queue.size():
		var shard := queue[at]
		at += 1
		for link in range(graph.first[shard], graph.first[shard + 1]):
			var bond := graph.link_bonds[link]
			if graph.bond_health[bond] <= 0.0 or weights.has(bond):
				continue
			var near := 1.0 - structure.bond_middle[bond].distance_to(point) / radius
			if shard == start:
				weights[bond] = STRUCK_SHARE * maxf(near, 0.5) * plan.bond_area[bond]
			elif near > 0.0:
				weights[bond] = near * near * plan.bond_area[bond]
			var other := graph.links[link]
			if (
				not seen.has(other)
				and structure.group[other] == owner
				and structure.center[other].distance_to(point) - plan.radius[other] < radius
			):
				seen[other] = true
				queue.append(other)
	var broken := 0
	var strength := Tuning.value("strength")
	for attempt in 3:  # what was too much for one bond goes on to the others
		var total := 0.0
		for bond in weights:
			total += weights[bond]
		if total <= 0.0 or energy < 1.0:
			break
		var rest := 0.0
		for bond: int in weights.keys():
			var share := energy * weights[bond] / total
			var need := structure.bond_toughness(bond) * strength * graph.bond_health[bond]
			if share >= need:
				rest += share - need
				graph.bond_health[bond] = 0.0
				weights.erase(bond)
				broken += 1
				_show_damage(structure, bond, 1.0)
			else:
				graph.bond_health[bond] *= 1.0 - share / need
				if share > need * 0.12:
					_show_damage(structure, bond, 1.0 - graph.bond_health[bond])
		energy = rest
	if owner == 0 and broken > 0:
		structure.needs_solve = true
	return broken


func _show_damage(structure: Structure, bond: int, amount: float) -> void:
	for shard: int in [structure.blueprint.bond_a[bond], structure.blueprint.bond_b[bond]]:
		_open_element(structure, structure.blueprint.element[shard])
		_canvas.bend(structure, shard, structure.material_of(shard).give * minf(amount, 1.0))


func _open_element(structure: Structure, element: int) -> void:
	if structure.element_whole[element]:
		_canvas.crack_open(structure, element)


func _kick_around(
	structure: Structure, start: int, point: Vector3, push: Vector3, radius: float
) -> void:
	var graph := structure.graph
	structure.kicks[start] = push
	for link in range(graph.first[start], graph.first[start + 1]):
		var other := graph.links[link]
		var near := 1.0 - structure.center[other].distance_to(point) / (radius * 1.5)
		if near > 0.0 and structure.group[other] == 0:
			structure.kicks[other] = push * near


func _blast_structure(
	structure: Structure, point: Vector3, energy: float, radius: float, push: float
) -> void:
	var nearest := -1
	var closest := radius
	var graph := structure.graph
	for shard in structure.center.size():
		var away := structure.center[shard] - point
		var distance := away.length()
		if distance > radius or not graph.standing[shard]:
			continue
		if distance < closest:
			closest = distance
			nearest = shard
		var near := 1.0 - distance / radius
		structure.kicks[shard] = (away.normalized() + Vector3.UP * 0.25) * push * near * near
		if near > 0.45:
			_open_element(structure, structure.blueprint.element[shard])
		_canvas.soot(structure, shard, smoothstep(0.25, 0.9, near) * 0.85)
	if nearest >= 0:
		var falloff := 1.0 - closest / radius
		_hurt(structure, nearest, point, energy * falloff, radius)


func _break_overloaded() -> void:
	for structure in structures:
		if structure.failing.is_empty():
			continue
		for bond: int in structure.failing.keys():
			if _clock < structure.failing[bond]:
				continue
			structure.failing.erase(bond)
			if structure.graph.bond_health[bond] <= 0.0:
				continue
			structure.graph.bond_health[bond] = 0.0
			structure.needs_solve = true
			_show_damage(structure, bond, 1.0)
			var material := structure.material_of(structure.blueprint.bond_a[bond])
			fx.give_way(material, structure.bond_middle[bond], structure.blueprint.bond_area[bond])
			if material.bursts:
				_burst(structure, bond)


## The weaker of two shards pressed together is squeezed out of the wall.
func _burst(structure: Structure, bond: int) -> void:
	var graph := structure.graph
	var a := structure.blueprint.bond_a[bond]
	var b := structure.blueprint.bond_b[bond]
	var between := structure.center[a] - structure.center[b]
	if absf(between.normalized().y) < 0.5:
		return
	var weaker := a if graph.mass[a] < graph.mass[b] else b
	if not graph.standing[weaker] or graph.anchored[weaker]:
		return
	for link in range(graph.first[weaker], graph.first[weaker + 1]):
		graph.bond_health[graph.link_bonds[link]] = 0.0
	_show_damage(structure, bond, 1.0)
	var out := structure.bond_middle[bond] - structure.middle
	out.y = 0.0
	structure.kicks[weaker] = out.normalized() * BURST_SPEED * randf_range(0.6, 1.4)


## One building per tick: who lost the ground falls, who carries too much starts to creak.
func _solve_next() -> void:
	for n in structures.size():
		_solve_turn = (_solve_turn + 1) % structures.size()
		var structure := structures[_solve_turn]
		if not structure.needs_solve:
			continue
		structure.needs_solve = false
		var began := Time.get_ticks_usec()
		structure.graph.solve(Tuning.value("weight") / Tuning.value("strength"))
		solve_ms = (Time.get_ticks_usec() - began) / 1000.0
		for island in structure.graph.islands:
			_pending.append({"structure": structure, "shards": island})
			var box := AABB(structure.center[island[0]], Vector3.ZERO)
			for shard in island:
				structure.stand_down(shard)
				box = box.expand(structure.center[shard])
			_disturbed.append(box.grow(0.3))
			fallen_in_a_row += island.size()
		_note_overload(structure)
		return


func _note_overload(structure: Structure) -> void:
	var overloaded := structure.graph.overloaded
	for bond: int in structure.failing.keys():
		if not overloaded.has(bond):
			structure.failing.erase(bond)
	var loudest := -1
	for bond in overloaded:
		if structure.failing.has(bond):
			continue
		var material := structure.material_of(structure.blueprint.bond_a[bond])
		var delay := randf_range(material.warning.x, material.warning.y) * Tuning.value("warning")
		structure.failing[bond] = _clock + delay / clampf(overloaded[bond], 1.0, 4.0)
		if loudest < 0 or overloaded[bond] > overloaded[loudest]:
			loudest = bond
	if loudest >= 0:
		var strained := structure.material_of(structure.blueprint.bond_a[loudest])
		fx.strain(strained, structure.bond_middle[loudest])


func _spawn_pending() -> void:
	var bodies := 0
	var shards := 0
	while not _pending.is_empty() and bodies < SPAWNS_PER_TICK and shards < SHARDS_PER_TICK:
		var next: Dictionary = _pending.pop_front()
		_launch(next.structure, next.shards, null, Vector3.ZERO)
		bodies += 1
		shards += (next.shards as PackedInt32Array).size()


func _split(structure: Structure, shards: PackedInt32Array) -> Array[PackedInt32Array]:
	var graph := structure.graph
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
			for link in range(graph.first[shard], graph.first[shard + 1]):
				var other := graph.links[link]
				if left.has(other) and graph.bond_health[graph.link_bonds[link]] > 0.0:
					left.erase(other)
					part.append(other)
		parts.append(part)
	return parts


## Makes one body out of shards that hold together. `parent` is the debris they broke off from.
func _launch(structure: Structure, shards: PackedInt32Array, parent: Debris, spin: Vector3) -> void:
	var plan := structure.blueprint
	var graph := structure.graph
	var frame := Transform3D.IDENTITY
	if parent:
		frame = parent.now * Transform3D(Basis.IDENTITY, -parent.origin)
	var mass := 0.0
	var volume := 0.0
	var origin := Vector3.ZERO
	var kick := Vector3.ZERO
	for shard in shards:
		var m := graph.mass[shard]
		mass += m
		volume += plan.volume[shard]
		origin += structure.center[shard] * m
		if structure.kicks.has(shard):
			kick += structure.kicks[shard] * m
			structure.kicks.erase(shard)
	origin /= mass
	kick /= mass
	var velocity := kick
	if parent:
		velocity += parent.velocity + spin.cross(frame * origin - parent.now.origin)
	var material := structure.material_of(shards[0])
	if shards.size() == 1 and volume < material.crumb_volume * Tuning.value("crumbs"):
		_crumble(structure, shards[0], frame * origin, velocity)
		return
	if _canvas.free_slot_count() < RESERVED_SLOTS:
		_drop_least()
	var slot := _canvas.take_slot()
	if slot < 0:
		_crumble(structure, shards[0], frame * origin, velocity)
		for shard in shards:
			_forget(structure, shard)
		return
	var debris := Debris.new()
	debris.id = _next_id
	_next_id += 1
	debris.slot = slot
	debris.structure = structure
	debris.shards = shards
	debris.origin = origin
	debris.mass = mass
	debris.volume = volume
	debris.velocity = velocity
	for shard in shards:
		var far := structure.center[shard].distance_to(origin) + plan.radius[shard]
		debris.reach = maxf(debris.reach, far)
	debris.now = Transform3D(frame.basis, frame * origin)
	debris.before = debris.now
	_make_body(debris, material, velocity, spin, volume < SMALL_VOLUME)
	_debris[debris.id] = debris
	_debris_of[debris.body] = debris
	_moving[debris.id] = debris
	_draw(debris, 1.0)
	# A chunk that broke off a flying one was braked together with it.
	debris.crushed_at = parent.crushed_at if parent else -1.0
	for shard in shards:
		structure.group[shard] = debris.id
		_canvas.move_shard(structure, shard, slot)
	if parent == null:
		fx.come_loose(material, frame * origin, volume)


func _make_body(
	debris: Debris, material: DestructMaterial, velocity: Vector3, spin: Vector3, small: bool
) -> void:
	var body := PhysicsServer3D.body_create()
	debris.body = body
	PhysicsServer3D.body_set_mode(body, PhysicsServer3D.BODY_MODE_RIGID)
	var step := ceili(debris.shards.size() / float(SHAPES_PER_BODY))
	for i in range(0, debris.shards.size(), step):
		var shard := debris.shards[i]
		var at := Transform3D(Basis.IDENTITY, debris.structure.center[shard] - debris.origin)
		PhysicsServer3D.body_add_shape(body, debris.structure.shapes[shard], at)
		debris.shape_shards.append(shard)
	PhysicsServer3D.body_set_param(body, PhysicsServer3D.BODY_PARAM_MASS, debris.mass)
	PhysicsServer3D.body_set_param(body, PhysicsServer3D.BODY_PARAM_FRICTION, material.friction)
	PhysicsServer3D.body_set_param(body, PhysicsServer3D.BODY_PARAM_BOUNCE, material.bounce)
	PhysicsServer3D.body_set_param(body, PhysicsServer3D.BODY_PARAM_LINEAR_DAMP, 0.04)
	PhysicsServer3D.body_set_param(body, PhysicsServer3D.BODY_PARAM_ANGULAR_DAMP, 0.35)
	PhysicsServer3D.body_set_collision_layer(body, SMALL_LAYER if small else BIG_LAYER)
	var mask := GROUND_LAYER | Structure.LAYER | BIG_LAYER
	PhysicsServer3D.body_set_collision_mask(body, mask if small else mask | PLAYER_LAYER)
	PhysicsServer3D.body_set_max_contacts_reported(
		body, CONTACTS if debris.shards.size() < CHUNK else CONTACTS * 4
	)
	PhysicsServer3D.body_set_state(body, PhysicsServer3D.BODY_STATE_TRANSFORM, debris.now)
	PhysicsServer3D.body_set_space(body, get_world_3d().space)
	PhysicsServer3D.body_set_state(body, PhysicsServer3D.BODY_STATE_LINEAR_VELOCITY, velocity)
	PhysicsServer3D.body_set_state(body, PhysicsServer3D.BODY_STATE_ANGULAR_VELOCITY, spin)
	PhysicsServer3D.body_set_state_sync_callback(body, _on_body_moved.bind(debris))


func _wake_disturbed() -> void:
	if _disturbed.is_empty():
		return
	for debris: Debris in _debris.values():
		if not debris.frozen:
			continue
		var stands_on := debris.footprint.grow(0.06)
		for box in _disturbed:
			if box.intersects(stands_on):
				_wake(debris)
				break
	_disturbed.clear()


func _wake(debris: Debris) -> void:
	debris.calm = 0.0
	if not debris.frozen:
		return
	debris.frozen = false
	debris.moved_off = false
	debris.velocity = Vector3.ZERO
	debris.awake = true
	_moving[debris.id] = debris
	PhysicsServer3D.body_set_mode(debris.body, PhysicsServer3D.BODY_MODE_RIGID)
	PhysicsServer3D.body_set_param(debris.body, PhysicsServer3D.BODY_PARAM_MASS, debris.mass)
	PhysicsServer3D.body_set_state(debris.body, PhysicsServer3D.BODY_STATE_SLEEPING, false)


func _crumble(structure: Structure, shard: int, point: Vector3, velocity: Vector3) -> void:
	fx.crumble(structure.material_of(shard), point, velocity, structure.blueprint.volume[shard])
	_forget(structure, shard)


func _forget(structure: Structure, shard: int) -> void:
	structure.group[shard] = -1
	_open_element(structure, structure.blueprint.element[shard])
	_canvas.hide_shard(structure, shard)


func _remove(debris: Debris) -> void:
	_lift(debris)
	_disturbed.append(AABB(debris.now.origin, Vector3.ZERO).grow(debris.reach + 0.05))
	PhysicsServer3D.free_rid(debris.body)
	_debris.erase(debris.id)
	_debris_of.erase(debris.body)
	_moving.erase(debris.id)
	_canvas.give_slot(debris.slot)


## Too much is moving: slow pieces rest, small ones turn to crumbs. Big ones always stay.
func _keep_limits() -> void:
	var extra := _moving.size() - int(Tuning.value("active"))
	if extra <= 0:
		return
	for debris: Debris in _moving.values():
		if debris.age < 1.0:
			continue
		if debris.shards.size() == 1 and debris.volume < SMALL_VOLUME:
			_crumble(debris.structure, debris.shards[0], debris.now.origin, debris.velocity)
			_remove(debris)
			extra -= 1
		elif debris.velocity.length_squared() < 0.5:
			_settled.append(debris.id)
			extra -= 1
		if extra <= 0:
			return


## Frees a slot: the smallest piece that already lies still disappears.
func _drop_least() -> void:
	var least: Debris = null
	for debris: Debris in _debris.values():
		if not debris.frozen or debris.shards.size() > 1:
			continue
		if least == null or debris.volume < least.volume:
			least = debris
	if least:
		_forget(least.structure, least.shards[0])
		_remove(least)
