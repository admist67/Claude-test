class_name Demolition
extends Node3D
## Everything that breaks. All damage comes in through strike() and explode(); falling debris hits
## what it lands on the same way. Collapses are never scripted: they follow from lost support.

signal blasted(point: Vector3, radius: float)

const BIG_LAYER := 4
const SMALL_LAYER := 8
const GROUND_LAYER := 1
const PLAYER_LAYER := 16
## Shards below this volume do not touch the player or each other.
const SMALL_VOLUME := 0.0035
const GRAVITY := Vector3(0, -9.8, 0)
const NOTICED_IMPACT := 1.4
const IMPACTS_PER_TICK := 8
const SPAWNS_PER_TICK := 14
const SHARDS_PER_TICK := 90
const RESERVED_SLOTS := 60
const DROPPED_AT_ONCE := 40
const WAKE_ROOM := 0.6
const WAKES_PER_TICK := 30
const WAKES_AT_LEAST := 2
## While more bodies move than should, blows between them break this share: no more small pieces.
const CROWDED_HARM := 0.4
## A chunk comes apart into so many bodies at once, the rest stays together until the next tick.
const PARTS_PER_TICK := 12
## Chunks from this many shards on are checked as a whole when they hit something.
const CHUNK := 14
## Debris slower than this for a while is put to rest.
const STILL_SPEED := 0.12
const STILL_TIME := 0.45
## Seconds after which even a piece that ought to topple is taken for wedged.
const STUCK := 2.0
## Seconds in which one that lost its hold picks up speed.
const JUST_WOKEN := 0.4
## Old debris is tired: after this many seconds it is put to rest at a higher speed.
const TIRED_AGE := 3.0
const TIRED_SPEED := 0.35
## How far a woken piece may shift before those lying on it are woken too.
const SHIFTED := 0.09
## Debris from this mass on presses on what still stands under it.
const HEAVY := 30.0
const WEIGHING := 0.25
## Metres per second a loose thing must get to leave its place.
const TOPPLES := 0.25
## This close to a charge, as a share of its radius, small shards are ground to crumbs.
const CORE := 0.62
const CORE_VOLUME := 0.02
const SMOKING := 6
## So many of the shards that fall mark the place from where a collapse runs on.
const WOUND_POINTS := 8
## Explosions shake a building loose: so many joules of them for each of its kilograms, without the
## strongest one, make all its weight count twice. Never more than so many times.
const SHAKEN_LOOSE := 0.38
const MOST_SHAKEN := 2.4
## A collapse runs so many metres from the blow, and so many more in a building that is all loose.
const ROOM := 2.0
const LOOSE_ROOM := 10.0
## It runs in full for so many seconds after the last blow, then joints hold more with every second.
const LASTS := 3.0
const LOOSE_LASTS := 12.0
const TIRES := 0.3
## An explosion that is farther away than this only breaks the windows: 0 at its edge, 1 at the wall.
const BESIDE := 0.5
## A blast that does no more than this to a piece, 1 being the most, leaves it hanging by its nails.
const FAINT := 0.15
const RUBBLE := &"leftovers"

var structures: Array[Structure] = []
## Milliseconds the last support calculation took.
var solve_ms := 0.0
## 1 when the phone keeps up, down to 0 when it does not: fewer things may move at once.
var ease := 1.0
## Tests run faster than real time, so there the game waits for every support calculation.
var patient := false
var fallen_in_a_row := 0

var _debris: Dictionary[int, Debris] = {}
var _debris_of: Dictionary[RID, Debris] = {}
var _shard_of: Dictionary[RID, Vector2i] = {}
var _moving: Dictionary[int, Debris] = {}
var _impacts: Array[Dictionary] = []
var _pending: Array[Dictionary] = []
## Boxes where support has just gone: debris that rests there must wake up.
var _disturbed: Array[AABB] = []
var _to_wake: Array[Debris] = []
## Bodies whose shards hold together no more, but which have not come apart yet.
var _unravelling: Array[Debris] = []
var _settled: Array[int] = []
var _lying := Rubble.new()
var _next_id := 1
var _clock := 0.0
var _solve_turn := 0
var _creaks := Creaks.new(self)
var _splinters := Splinters.new(self)
var _building_job := SupportJob.new()
var _lying_job := SupportJob.new()
## Big chunks that lay down: may be too heavy for themselves on the few points they rest on.
var _to_check: Array[Debris] = []
## The second half of a tick's work has yet to be done; this very frame had a tick.
var _owed := false
var _ticked := false

@onready var fx: Fx = $Fx
@onready var canvas: ShardCanvas = $Canvas


## `paint` swaps surfaces, see ShardCanvas. Call finish_map() after the last building.
func add_building(building: String, place: Transform3D, paint := {}) -> Structure:
	var structure := Structure.new(Blueprint.read(building), place, get_world_3d().space)
	structure.index = structures.size()
	structures.append(structure)
	canvas.add(structure, paint)
	for shard in structure.bodies.size():
		_shard_of[structure.bodies[shard]] = Vector2i(structure.index, shard)
	return structure


func finish_map() -> void:
	canvas.finish()


## One blow. `hit` is what a ray query returned. A quiet one leaves dust and sound to the tool.
func strike(
	hit: Dictionary, direction: Vector3, energy: float, radius: float, push: float, quiet := false
) -> void:
	var body: RID = hit.rid
	if _shard_of.has(body):
		var at := _shard_of[body]
		var structure := structures[at.x]
		_kick_around(structure, at.y, hit.position, direction * push, radius)
		if _hurt(structure, at.y, hit.position, energy, radius) > 0:
			structure.notch.hit(structure, direction, energy)
		structure.hit_at(hit.position, _clock)
		if not quiet:
			fx.hit(structure.material_of(at.y), hit.position, hit.normal, energy)
		var gained := minf(push, energy * 0.35 / structure.total_mass)
		_topple(structure, hit.position, direction * gained)
	elif _debris_of.has(body):
		var debris := _debris_of[body]
		var shard := debris.shape_shards[clampi(hit.shape, 0, debris.shape_shards.size() - 1)]
		if not quiet:
			fx.hit(debris.structure.material_of(shard), hit.position, hit.normal, energy)
		wake(debris)
		if not debris.moved_off:
			debris.slip_out(direction)
		var speed := minf(push, energy * 0.35 / maxf(debris.mass, 1.0))
		PhysicsServer3D.body_apply_impulse(
			body, direction * speed * debris.mass, hit.position - debris.now.origin
		)
		hurt_debris(debris, shard, hit.position, energy, radius)


## A heavy fast body meets something on its way. Returns the velocity it goes on with: through the
## hole it made, or slowly back if it did not get through.
func pierce(hit: Dictionary, velocity: Vector3, mass: float, energy: float) -> Vector3:
	var way := velocity.normalized()
	var at: Vector3 = hit.position
	if _debris_of.has(hit.rid):
		var debris := _debris_of[hit.rid]
		strike(hit, way, energy * 0.5, 0.6, velocity.length() * mass / (mass + debris.mass))
		return velocity * clampf(1.0 - debris.mass / (mass + debris.mass), 0.1, 0.8)
	if not _shard_of.has(hit.rid):
		return Vector3.ZERO
	var spot := _shard_of[hit.rid]
	var structure := structures[spot.x]
	var shard := spot.y
	fx.hit(structure.material_of(shard), at, hit.normal, energy * 0.12)
	if structure.blueprint.loose and structure.total_mass < mass * 20.0:
		var given := velocity * mass / (mass + structure.total_mass)
		_hurt(structure, shard, at, energy * 0.5, 0.6)
		_topple(structure, at, given)
		return velocity * clampf(1.0 - structure.total_mass / (mass * 6.0), 0.1, 0.85)
	var need := structure.grip_of(shard) * Tuning.value("strength")
	if need > energy * 0.8:
		_kick_around(structure, shard, at, way * 3.0, 0.8)
		if _hurt(structure, shard, at, energy, 0.8) > 0:
			structure.notch.hit(structure, way, energy)
		structure.hit_at(at, _clock)
		return velocity.bounce(hit.normal) * 0.12
	var shared := velocity * mass / (mass + structure.graph.mass[shard])
	_kick_around(structure, shard, at, shared * 0.5, 0.7)
	_hurt(structure, shard, at, (energy - need) * 0.4, 0.75)
	structure.notch.hit(structure, way, energy)
	_cut_loose(structure, shard)
	structure.kicks[shard] = shared.limit_length(15.0)
	_let_go(structure, PackedInt32Array([shard]), true)
	structure.hit_at(at, _clock)
	return velocity * sqrt(maxf(0.0, (energy - need) * 0.5 / energy))


func explode(point: Vector3, energy: float, radius: float, push: float) -> void:
	fx.explosion(point, radius)
	blasted.emit(point, radius)
	_splinters.note_blast(point, energy, radius)
	for structure in structures:
		if structure.box.grow(radius).has_point(point):
			_blast_structure(structure, point, energy, radius, push)
			structure.hit_at(point, _clock)
	for debris: Debris in _debris.values():
		var away := debris.now.origin - point
		var distance := away.length()
		if distance > radius * 1.6:
			continue
		var share := pow(1.0 - distance / (radius * 1.6), 2.0)
		if share < FAINT and debris.is_nailed():
			continue
		wake(debris)
		var speed := push * share * minf(1.0, 60.0 / debris.mass + 0.15)
		var up := Vector3.UP * speed * 0.3
		PhysicsServer3D.body_apply_central_impulse(
			debris.body, (away.normalized() * speed + up) * debris.mass
		)
		if share > FAINT:
			_queue_impact(debris, -1, point, energy * share * 0.25, Vector3.ZERO, RID(), [], 0.0)


## The whole map as new, at once.
func restore() -> void:
	_building_job.drop()
	_lying_job.drop()
	_owed = false
	_to_check.clear()
	fx.smoking.clear()
	get_tree().call_group(RUBBLE, &"queue_free")
	for debris: Debris in _debris.values():
		PhysicsServer3D.free_rid(debris.body)
	_lying.clear()
	for list: Variant in [_debris, _debris_of, _moving, _impacts, _pending, _disturbed]:
		list.clear()
	for list: Variant in [_to_wake, _unravelling, _settled, _creaks, _splinters]:
		list.clear()
	for structure in structures:
		structure.restore()
	canvas.restore()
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


## Seconds of its own time.
func clock() -> float:
	return _clock


func moving_count() -> int:
	return _moving.size()


## How many bodies move, as a share of those that may move at once.
func crowd() -> float:
	return _moving.size() / float(_most_moving())


func debris_count() -> int:
	return _debris.size()


func has(debris: Debris) -> bool:
	return _debris.has(debris.id)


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


## Where a rider is now. Returns null once its shard is gone, but if that only broke it goes on with
## the piece it is on.
func ride_transform(rider: Dictionary) -> Variant:
	var owner := (rider.structure as Structure).group[rider.shard]
	if owner < 0 and _splinters.follow(rider):
		owner = rider.structure.group[rider.shard]
	if owner == 0:
		return Transform3D.IDENTITY
	if owner < 0 or not _debris.has(owner):
		return null
	return _debris[owner].now * Transform3D(Basis.IDENTITY, -_debris[owner].origin)


func _exit_tree() -> void:
	restore()
	for structure in structures:
		structure.free_bodies()
	Blueprint.forget_all()


func _physics_process(delta: float) -> void:
	_clock += delta
	if _owed:  # no frame came in between
		_weaken()
	for id: int in _moving.keys():
		var debris := _moving[id]
		if not debris.awake:  # fell asleep by itself
			_weigh(PhysicsServer3D.body_get_direct_state(debris.body), debris)
			if debris.touches == 0:
				debris.stir()
			elif not debris.loses_balance():
				_settled.append(id)
		debris.awake = false  # the physics server reports again if it still moves
	_splinters.tick()
	_take_impacts()
	_freeze_settled()
	_unravel()
	_owed = true
	_ticked = true
	if Engine.physics_ticks_per_second > FrameKeeper.FEW_TICKS:
		_weaken()
	_wake_disturbed()
	_keep_limits()
	fx.ease = ease
	fx.trail_all(delta)
	for id in _moving:
		var debris := _moving[id]
		if debris.calm < 0.1 and not debris.fresh:
			var flight := debris.flight()
			canvas.place_slot(debris.slot, flight.basis, flight.origin)
		debris.fresh = false
	canvas.flush()


func _process(_delta: float) -> void:
	if _owed and not _ticked:
		_weaken()
	_ticked = false
	canvas.show_part(Engine.get_physics_interpolation_fraction())


## What gives way and what falls off. While ticks are rare this is done in the frame after the
## tick, or that one would be late. Asks the physics server nothing: it is at work by then.
func _weaken() -> void:
	_owed = false
	_creaks.tick()
	_solve_next()
	_check_lying()
	_spawn_pending()


## The physics server calls this every tick for every body that is awake.
func _on_body_moved(state: PhysicsDirectBodyState3D, debris: Debris) -> void:
	if debris.frozen:
		return
	debris.now = state.transform
	debris.awake = true
	debris.age += state.step
	_moving[debris.id] = debris
	var was := debris.velocity
	var velocity := state.linear_velocity
	debris.velocity = velocity
	var still := STILL_SPEED if debris.age < TIRED_AGE else TIRED_SPEED
	var contacts := state.get_contact_count()
	if contacts > 0 and velocity.length_squared() < still * still:
		debris.calm += state.step
		# One that was woken for nothing goes back to rest sooner.
		if (
			debris.calm > (STILL_TIME if debris.moved_off else STILL_TIME * 0.4)
			and not debris.frozen
		):
			_weigh(state, debris)
			if not debris.loses_balance() and (debris.balanced() or debris.calm > STUCK):
				_settled.append(debris.id)
	else:
		debris.calm = 0.0
	if (
		not debris.moved_off
		and debris.now.origin.distance_squared_to(debris.rest) > SHIFTED * SHIFTED
	):
		debris.moved_off = true
	if (
		not debris.holds.is_empty()
		and debris.now.origin.distance_squared_to(debris.held_at) > SHIFTED * SHIFTED
	):
		_wake_those_on(debris)
	debris.rub(contacts > 0, state.step)
	if contacts > 0 and debris.mass > HEAVY and _clock - debris.weighed_at > WEIGHING:
		_weigh(state, debris)
	if contacts == 0 or debris.age < 0.04:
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
	debris.under.clear()
	debris.on_building = false
	debris.touches = state.get_contact_count()
	if debris.touches == 0:
		return
	debris.footprint = AABB(state.get_contact_local_position(0), Vector3.ZERO)
	for i in state.get_contact_count():
		debris.footprint = debris.footprint.expand(state.get_contact_local_position(i))
		var other := state.get_contact_collider(i)
		if _debris_of.has(other):
			debris.under[other] = true
		elif _shard_of.has(other):
			debris.on_building = true
			Notch.lean(structures[_shard_of[other].x], debris, state.get_contact_local_position(i))
		elif not Thing.bears(state.get_contact_collider_object(i)):
			debris.touches = 0  # what it lay on has just gone
			return
	var total := 0.0
	for i in state.get_contact_count():
		total += state.get_contact_impulse(i).length()
	if debris.mass < HEAVY or total <= 0.0:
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
			structures[at.x].wound_at([state.get_contact_local_position(i)], _clock)
			structures[at.x].needs_solve = true
	debris.feet = feet


func _lift(debris: Debris) -> void:
	for at in debris.resting:
		var graph := structures[at.x].graph
		graph.burden[at.y] = maxf(graph.burden[at.y] - debris.resting[at], 0.0)
	debris.resting.clear()


## Debris that calmed down turns into a still body: one trembling brick would otherwise keep the
## whole heap awake.
func _freeze_settled() -> void:
	for id in _settled:
		if not _debris.has(id):
			continue
		var debris := _debris[id]
		if not _debris_of.has_all(debris.under.keys()):  # what it lay on broke this very moment
			debris.stir()
			continue
		if debris.shards.size() >= CHUNK and debris.mass > HEAVY and not debris.feet.is_empty():
			if not _to_check.has(debris):
				_to_check.append(debris)
		debris.frozen = true
		debris.rest = debris.now.origin
		var flight := debris.flight()
		canvas.place_slot(debris.slot, flight.basis, flight.origin)
		_moving.erase(id)
		_lying.add(debris)
		for other in debris.under:
			_debris_of[other].hold(id)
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
	if crowd() > 1.0:
		energy *= CROWDED_HARM
	var point: Vector3 = impact.point
	var shard: int = debris.shape_shards[clampi(impact.shape, 0, debris.shape_shards.size() - 1)]
	if impact.shape < 0:
		shard = debris.nearest_shard(point)
	var speed := (impact.was as Vector3).length()
	fx.land(debris.structure.material_of(shard), point, energy, speed, debris.volume)
	var radius := 0.35 + 0.35 * pow(debris.volume, 1.0 / 3.0) * minf(speed * 0.4 + 0.6, 2.5)
	if _shard_of.has(impact.other) and energy > 25.0:
		var at := _shard_of[impact.other]
		var structure := structures[at.x]
		var push := (impact.was as Vector3) * minf(0.5, debris.mass / 150.0)
		_kick_around(structure, at.y, point, push, radius)
		_hurt(structure, at.y, point, energy * 0.5, radius)
		var gained := debris.mass / (debris.mass + structure.total_mass) * 0.6
		_topple(structure, point, (impact.was as Vector3) * gained)
		Notch.lean(structure, debris, point)
	elif _debris_of.has(impact.other):
		energy *= 0.6
		_push_frozen(_debris_of[impact.other], debris, impact)
	if not _splinters.land(debris, impact):
		hurt_debris(debris, shard, point, energy * 0.5, radius)


## A frozen piece does not give way by itself: pass it the push it should have felt.
func _push_frozen(lying: Debris, falling: Debris, impact: Dictionary) -> void:
	if not lying.frozen or impact.energy < 30.0 or falling.mass < lying.mass * 0.15:
		return
	wake(lying)
	var push: Vector3 = impact.was * falling.mass * 0.4
	PhysicsServer3D.body_apply_impulse(
		lying.body, push.limit_length(lying.mass * 4.0), impact.point - lying.now.origin
	)


func snap(structure: Structure, bonds: Dictionary[int, float]) -> void:
	for bond in bonds:
		if structure.graph.bond_health[bond] > 0.0:
			structure.graph.bond_health[bond] = 0.0
			show_damage(structure, bond, 1.0)


## The same question for chunks at rest, one at a time and in another thread.
func _check_lying() -> void:
	if _lying_job.take(patient):
		var lay: Debris = _lying_job.about
		if _debris.has(lay.id) and lay.frozen and not _lying_job.graph.overloaded.is_empty():
			snap(lay.structure, _lying_job.graph.overloaded)
			fall_apart(lay)
	while not _to_check.is_empty() and not _lying_job.busy():
		var debris: Debris = _to_check.pop_front()
		if not _debris.has(debris.id) or not debris.frozen:
			continue
		var copy := debris.structure.graph.snapshot()
		var weight := Tuning.value("weight") / Tuning.value("strength")
		var work := copy.solve_chunk.bind(debris.shards, debris.feet, weight)
		_lying_job.begin(debris, copy, work, _clock)


## Damage inside a flying group; it falls apart into what still holds together.
func hurt_debris(debris: Debris, shard: int, point: Vector3, energy: float, radius: float) -> void:
	var structure := debris.structure
	if debris.shards.size() == 1:
		var material := structure.material_of(shard)
		var limit := material.crumble * debris.volume / maxf(Tuning.value("crumbs"), 0.01)
		if debris.volume < material.keep_volume and energy > limit * Tuning.value("strength"):
			_crumble(structure, shard, debris.now.origin, debris.velocity)
			_remove(debris)
		else:
			_splinters.hit(debris, point, energy)
		return
	var home := debris.now.affine_inverse() * point + debris.origin
	if _hurt(structure, shard, home, energy, radius) == 0:
		return
	fall_apart(debris)


## Replaces debris by the groups that still hold together. Returns false if it is still one.
func fall_apart(debris: Debris) -> bool:
	var structure := debris.structure
	var parts := structure.graph.split(debris.shards)
	if parts.size() < 2:
		return false
	var rest := PackedInt32Array()
	if parts.size() > PARTS_PER_TICK:
		parts.sort_custom(
			func(a: PackedInt32Array, b: PackedInt32Array) -> bool: return a.size() > b.size()
		)
		for part: PackedInt32Array in parts.slice(PARTS_PER_TICK):
			rest.append_array(part)
		parts.resize(PARTS_PER_TICK)
		parts.append(rest)
	var made := break_into(debris, structure, parts)
	if not rest.is_empty() and not made.is_empty() and made[-1].shards[0] == rest[0]:
		_unravelling.append(made[-1])
	return true


## Puts bodies made of these shards in the place of debris. Returns those that did not go to crumbs.
func break_into(
	debris: Debris, structure: Structure, parts: Array[PackedInt32Array]
) -> Array[Debris]:
	var spin := Vector3.ZERO
	if not debris.frozen:
		spin = PhysicsServer3D.body_get_state(
			debris.body, PhysicsServer3D.BODY_STATE_ANGULAR_VELOCITY
		)
	_remove(debris, false)
	var made: Array[Debris] = []
	for part in parts:
		var piece := _launch(structure, part, debris, spin)
		if piece:
			made.append(piece)
		else:
			_wake_those_on(debris)
	return made


func _unravel() -> void:
	var now := _unravelling
	_unravelling = []
	for debris in now:
		if _debris.has(debris.id):
			fall_apart(debris)


## Spreads energy over the bonds around the point. Returns how many bonds broke.
func _hurt(structure: Structure, start: int, point: Vector3, energy: float, radius: float) -> int:
	var strength := Tuning.value("strength")
	var harm := Damage.spread(structure, start, point, energy, radius, strength)
	var broken := 0
	for bond in harm:
		if bond >= 0:
			show_damage(structure, bond, harm[bond])
		if harm[bond] >= 1.0:
			broken += 1
	if structure.group[start] == 0 and broken > 0:
		structure.needs_solve = true
		if not structure.is_slight(structure.graph.mass[start]) or not structure.is_wounded(_clock):
			structure.wound_at([point], _clock)
	return broken


## A thing that only stands there goes off as a whole. `at` is where it was pushed.
func _topple(structure: Structure, at: Vector3, push: Vector3) -> void:
	if not structure.blueprint.loose or push.length() < TOPPLES:
		return
	var all := PackedInt32Array()
	for shard in structure.center.size():
		if structure.graph.standing[shard]:
			all.append(shard)
			# Pushed above its middle it tips over, below it the feet are swept away.
			var lever := (
				(structure.center[shard].y - structure.middle.y) * (at.y - structure.middle.y)
			)
			structure.kicks[shard] = push * clampf(1.0 + lever * 4.0, 0.2, 2.0)
	if not all.is_empty():
		_let_go(structure, all, true)


func show_damage(structure: Structure, bond: int, amount: float) -> void:
	for shard: int in [structure.blueprint.bond_a[bond], structure.blueprint.bond_b[bond]]:
		_open_element(structure, structure.blueprint.element[shard])
		canvas.bend(structure, shard, structure.material_of(shard).give * minf(amount, 1.0))


func _open_element(structure: Structure, element: int) -> void:
	if structure.element_whole[element]:
		canvas.crack_open(structure, element)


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
	var core := PackedInt32Array()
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
		if near > CORE and structure.blueprint.volume[shard] < CORE_VOLUME:
			core.append(shard)
		canvas.soot(structure, shard, smoothstep(0.25, 0.9, near) * 0.85)
	if nearest >= 0:
		var falloff := 1.0 - closest / radius
		var broken := _hurt(structure, nearest, point, energy * falloff, radius)
		if broken > 0:
			structure.notch.blast(structure, point, energy * falloff)
			if falloff > BESIDE:
				structure.shake(energy, _clock)
		var away := point.direction_to(structure.middle) + Vector3.UP * 0.35
		_topple(structure, point, away * minf(push, energy * 0.05 / structure.total_mass) * falloff)
	for shard in core:
		structure.wound_at([structure.center[shard]], _clock)
		if structure.graph.standing[shard] and structure.material_of(shard).keep_volume > 0.0:
			_cut_loose(structure, shard)
			structure.stand_down(shard)
			_crumble(structure, shard, structure.center[shard], structure.kicks[shard])
			structure.kicks.erase(shard)


func _cut_loose(structure: Structure, shard: int) -> void:
	var graph := structure.graph
	for link in range(graph.first[shard], graph.first[shard + 1]):
		var bond := graph.link_bonds[link]
		if graph.bond_health[bond] > 0.0:
			graph.bond_health[bond] = 0.0
			show_damage(structure, bond, 1.0)
	graph.root_health[shard] = 0.0
	structure.needs_solve = true


## One building at a time, in another thread: what lost the ground falls, what strains creaks.
func _solve_next() -> void:
	if _building_job.take(patient):
		solve_ms = _building_job.graph.spent_ms
		_creaks.excuse(_building_job.about, _clock - _building_job.asked_at)
		_take_answer(_building_job.about, _building_job.graph)
	if _building_job.busy():
		return
	for n in structures.size():
		_solve_turn = (_solve_turn + 1) % structures.size()
		var structure := structures[_solve_turn]
		var changed := structure.needs_solve
		if not changed and structure.settling <= 0:
			continue
		structure.needs_solve = false
		if changed and structure.is_wounded(_clock):
			structure.settling = Creaks.SETTLED
		var copy := structure.graph.snapshot()
		copy.wounds = structure.wounds()
		copy.blows = structure.blows()
		var weight := Tuning.value("weight") / Tuning.value("strength")
		var loose := structure.shaken / structure.total_mass / SHAKEN_LOOSE
		weight *= minf(1.0 + loose, MOST_SHAKEN)
		copy.room = ROOM + LOOSE_ROOM * loose
		var late := _clock - structure.blown_at - LASTS - LOOSE_LASTS * loose
		copy.tired = maxf(late, 0.0) * TIRES
		var work := copy.solve_twice.bind(weight, changed, structure.shaken == 0.0)
		_building_job.begin(structure, copy, work, _clock)
		return


func _take_answer(structure: Structure, answer: SupportGraph) -> void:
	for island in answer.islands:
		var loose := PackedInt32Array()
		for shard in island:
			if structure.graph.standing[shard]:  # a ball may have knocked it out meanwhile
				loose.append(shard)
		if not loose.is_empty():
			_let_go(structure, loose)
			structure.needs_solve = true  # the rest is weaker now, and the hole is bigger
	answer.overloaded.merge(structure.hinge(), true)
	_creaks.note(structure, answer)


## These shards stand no more and wait for a body of their own.
func _let_go(structure: Structure, shards: PackedInt32Array, first := false) -> void:
	var box := AABB(structure.center[shards[0]], Vector3.ZERO)
	var lost_before := structure.lost_mass
	var side := structure.side()  # later cuts of the stump do not turn what falls already
	for shard in shards:
		structure.stand_down(shard)
		box = box.expand(structure.center[shard])
	if not structure.is_slight(structure.lost_mass - lost_before):
		var hole := PackedVector3Array()
		for n in range(0, shards.size(), ceili(shards.size() / float(WOUND_POINTS))):
			hole.append(structure.center[shards[n]])
		structure.wound_at(hole, _clock)
	_disturbed.append(box.grow(0.3))
	fallen_in_a_row += shards.size()
	if side.is_zero_approx():
		side = structure.side()
	var next := {"structure": structure, "shards": shards, "side": side}
	if first:
		_pending.push_front(next)
	else:
		_pending.append(next)


func _spawn_pending() -> void:
	var bodies := 0
	var shards := 0
	while not _pending.is_empty() and bodies < SPAWNS_PER_TICK and shards < SHARDS_PER_TICK:
		var next: Dictionary = _pending.pop_front()
		# Blows may have cut the group further while it waited.
		for part in (next.structure as Structure).graph.split(next.shards):
			var debris := _launch(next.structure, part, null, next.side)
			if debris and part.size() < Splinters.FEW:
				_splinters.watch(debris)
			bodies += 1
		shards += (next.shards as PackedInt32Array).size()


## Makes one body out of shards that hold together. `parent` is the debris they broke off from.
## `turn` as in Debris.gather(). Returns null if they went to crumbs.
func _launch(
	structure: Structure, shards: PackedInt32Array, parent: Debris, turn: Vector3
) -> Debris:
	var debris := Debris.gather(structure, shards, parent, turn)
	var at := debris.now.origin
	var material := structure.material_of(shards[0])
	if shards.size() == 1 and debris.volume < material.crumb_volume * Tuning.value("crumbs"):
		_crumble(structure, shards[0], at, debris.velocity)
		return null
	if canvas.free_slot_count() < RESERVED_SLOTS:
		_drop_least()
	debris.slot = canvas.take_slot()
	if debris.slot < 0:
		_crumble(structure, shards[0], at, debris.velocity)
		for shard in shards:
			_forget(structure, shard)
		return null
	if parent:  # what lay on the whole lies on its parts
		debris.holds = parent.holds.duplicate()
		debris.held_at = debris.now.origin
	debris.id = _next_id
	_next_id += 1
	debris.make_body(get_world_3d().space, material, _on_body_moved)
	if parent == null and debris.kick.length_squared() > 1.0:
		debris.slip_out(debris.kick.normalized())
	_debris[debris.id] = debris
	_debris_of[debris.body] = debris
	_moving[debris.id] = debris
	var flight := debris.flight()
	canvas.put_slot(
		debris.slot, flight.basis, flight.origin, parent.slot if parent else ShardCanvas.STILL
	)
	for shard in shards:
		structure.group[shard] = debris.id
		# A sound element flies as its shards too: the whole one is drawn only where it was built.
		_open_element(structure, structure.blueprint.element[shard])
		canvas.move_shard(structure, shard, debris.slot)
	if parent == null:
		fx.come_loose(material, at, debris.volume)
		if (
			debris.kick.length() > 4.0
			and debris.volume > SMALL_VOLUME
			and fx.smoking.size() < SMOKING
		):
			debris.smoking = randf_range(0.5, 1.1)
			fx.smoking.append(debris)
	return debris


func _wake_disturbed() -> void:
	# When the whole heap wants to move, it does so in turns; but the turn always moves on, or
	# pieces hang in the air with nothing under them.
	var room := int(_most_moving() * WAKE_ROOM) - _moving.size()
	room = clampi(room, WAKES_AT_LEAST, WAKES_PER_TICK)
	while room > 0:
		if _to_wake.is_empty():
			if _disturbed.is_empty():
				return
			_to_wake.append_array(_lying.leaning_in(_disturbed.pop_front()))
			continue
		var debris: Debris = _to_wake.pop_back()
		if debris.frozen and _debris.has(debris.id):
			wake(debris)
			room -= 1


func _wake_those_on(debris: Debris) -> void:
	for id in debris.holds:
		if _debris.has(id) and _debris[id].frozen:
			_to_wake.append(_debris[id])
	debris.holds.clear()


func wake(debris: Debris) -> void:
	debris.calm = 0.0
	if not debris.frozen:
		return
	_lying.remove(debris)
	debris.frozen = false
	debris.nails.clear()
	debris.moved_off = false
	debris.woken_at = _clock
	debris.velocity = Vector3.ZERO
	debris.awake = true
	_moving[debris.id] = debris
	PhysicsServer3D.body_set_mode(debris.body, PhysicsServer3D.BODY_MODE_RIGID)
	PhysicsServer3D.body_set_param(debris.body, PhysicsServer3D.BODY_PARAM_MASS, debris.mass)
	debris.stir()


func _crumble(structure: Structure, shard: int, point: Vector3, velocity: Vector3) -> void:
	fx.crumble(structure.material_of(shard), point, velocity, structure.blueprint.volume[shard])
	_forget(structure, shard)


func _forget(structure: Structure, shard: int) -> void:
	structure.group[shard] = -1
	_open_element(structure, structure.blueprint.element[shard])
	canvas.hide_shard(structure, shard)


## `leaves_a_hole` is false when its own parts take its place: they tell when they really move.
func _remove(debris: Debris, leaves_a_hole := true) -> void:
	_lift(debris)
	if leaves_a_hole:
		_wake_those_on(debris)
	if debris.frozen:
		_lying.remove(debris)
	PhysicsServer3D.free_rid(debris.body)
	_debris.erase(debris.id)
	_debris_of.erase(debris.body)
	_moving.erase(debris.id)
	canvas.give_slot(debris.slot)
	debris.smoking = 0.0


func _most_moving() -> int:
	return int(Tuning.value("active") * lerpf(0.45, 1.0, ease))


## Too much is moving: slow pieces rest, small ones turn to crumbs. Big ones always stay.
func _keep_limits() -> void:
	var extra := _moving.size() - _most_moving()
	if extra <= 0:
		return
	for debris: Debris in _moving.values():
		if debris.age < 1.0 or _clock - debris.woken_at < JUST_WOKEN:
			continue
		if debris.shards.size() == 1 and debris.volume < SMALL_VOLUME:
			_crumble(debris.structure, debris.shards[0], debris.now.origin, debris.velocity)
			_remove(debris)
			extra -= 1
		elif debris.velocity.length_squared() < 0.5:
			_weigh(PhysicsServer3D.body_get_direct_state(debris.body), debris)
			if debris.balanced() and not debris.is_candle():
				_settled.append(debris.id)
				extra -= 1
		if extra <= 0:
			return


## Frees slots: the smallest pieces that already lie still disappear.
func _drop_least() -> void:
	for debris in _lying.least(DROPPED_AT_ONCE):
		_forget(debris.structure, debris.shards[0])
		_remove(debris)
