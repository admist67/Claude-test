class_name Ascent
extends RefCounted
## A rope draws the player up to a hook: round the edge that is in the way, over it and onto the
## feet. Where there is nothing to stand on near the hook, the player hangs below it.

enum { GOES, STANDS, HANGS }

const FAST := 6.0
const GAINS := 11.0
const BRAKES := 9.0
## Hands above the feet of one who hangs.
const HANDS := 1.92
const OFF_WALL := 0.42
## With the ground this near one stands on it, rope or not.
const STANDING := Vector3(0, -0.35, 0)
## How far above the hook there may be something to stand on, what is near is looked at first, and
## how far aside of it.
const RISES: Array[float] = [1.9, 3.3]
const RINGS: Array[float] = [0.3, 0.6, 0.95, 1.35]
const AROUND := 8
const FLAT := 0.6
const LINES: Array[float] = [0.3, 1.0, 1.7]
const SOLID := 1 | Structure.LAYER | Demolition.BIG_LAYER
## Metres in front of an edge from which it goes over it.
const BACKS: Array[float] = [0.6, 1.0, 1.5, 2.2, 3.2, 4.5, 6.0]
const LIFT := 0.22
## So fast it turns from one part of the way into the next.
const CORNER := 2.6
const NEAR := 0.3
## Stuck so long, it looks for another way, and then hangs where it is.
const PATIENCE := 0.3
const TRIES := 2
## The hook went on with what it holds.
const MOVED := 0.8
## So many places are tried in one tick: the rope tightens meanwhile.
const AT_ONCE := 3

var hook := Vector3.ZERO
var state := GOES

var _normal := Vector3.UP
var _way: Array[Vector3] = []
var _perch := false
var _planned_for := Vector3.INF
## What is left of the plan: heights to look at, and places where one could stand.
var _plans := false
var _rises: Array[float] = []
var _untried: Array[Vector3] = []
var _stuck := 0.0
var _tries := 0
var _body := CapsuleShape3D.new()


func _init(at: Vector3, normal: Vector3) -> void:
	hook = at
	_normal = normal
	_body.radius = 0.28
	_body.height = 1.7


## Moves the player on by one tick. Returns the state it is in then.
func draw(player: Player, delta: float) -> int:
	state = _go_on(player, delta)
	return state


func _go_on(player: Player, delta: float) -> int:
	if hook.distance_to(_planned_for) > MOVED and not _plans:
		_planned_for = hook
		_stuck = 0.0
		_rises = RISES.duplicate()
		_untried.clear()
		_plans = true
	if _plans:
		_plans = not _plan(player)
	if _way.is_empty():
		player.velocity = Vector3.ZERO
		return GOES
	while _way.size() > 1 and player.global_position.distance_to(_way[0]) < NEAR:
		_way.remove_at(0)
	var on := _way[0] - player.global_position
	var last := CORNER if _way.size() > 1 else 0.0
	var fast := minf(sqrt(last * last + 2.0 * BRAKES * on.length()), FAST)
	player.velocity = player.velocity.move_toward(
		on.limit_length(1.0).normalized() * fast, _push(on) * delta
	)
	if _way.size() == 1 and on.length() < player.velocity.length() * delta + 0.02:
		player.velocity = on / delta
	var before := player.global_position
	player.move_and_slide()
	if _way.size() == 1 and player.global_position.distance_to(_way[0]) < 0.05:
		player.velocity = Vector3.ZERO
		return STANDS if _perch or player.test_move(player.global_transform, STANDING) else HANGS
	_notice(player, before, delta)
	return GOES


func _push(on: Vector3) -> float:
	return GAINS * (2.0 if on.length() < 1.5 else 1.0)


## Something stands in the way after all: first up, then from a little farther off.
func _notice(player: Player, before: Vector3, delta: float) -> void:
	var made := before.distance_to(player.global_position)
	_stuck = _stuck + delta if made < 0.5 * delta else 0.0
	if _stuck < PATIENCE:
		return
	_stuck = 0.0
	_tries += 1
	if _tries > TRIES:  # so it stays here
		_way = [player.global_position]
		_perch = false
		return
	var off := (player.global_position - hook) * Vector3(1, 0, 1)
	_way.push_front(player.global_position + off.normalized() * 0.7 * _tries + Vector3.UP * 0.5)


## Looks for a way, a little of it each tick. Returns whether that is done.
func _plan(player: Player) -> bool:
	var from := player.global_position
	var space := player.get_world_3d().direct_space_state
	for n in AT_ONCE:
		if _untried.is_empty():
			if _rises.is_empty():
				_hang(space, from)
				return true
			_untried = _spots(space, from, _rises.pop_front())
			return false
		var way := _way_to(space, from, _untried.pop_front())
		if way:
			_way = way
			_perch = true
			return true
	return false


## Nowhere to stand: below the hook.
func _hang(space: PhysicsDirectSpaceState3D, from: Vector3) -> void:
	_perch = false
	var out := Vector3(_normal.x, 0, _normal.z)
	if out.length() < 0.3:
		out = Vector3.ZERO
	var under := hook + out.normalized() * OFF_WALL - Vector3.UP * HANDS
	var floor_below := _ray(space, under + Vector3.UP * HANDS, under)
	if floor_below:  # hooked low: just goes there
		under.y = floor_below.position.y + 0.02
	_way = _way_to(space, from, under)
	if _way.is_empty():
		_way = [under]


## Where one could stand near the hook, the nearest first.
func _spots(space: PhysicsDirectSpaceState3D, from: Vector3, rise: float) -> Array[Vector3]:
	var inward := -Vector3(_normal.x, 0, _normal.z)
	inward = inward.normalized() if inward.length() > 0.2 else Vector3.FORWARD
	var asides: Array[Vector3] = [Vector3.ZERO]
	for ring in RINGS:
		for i in AROUND:
			# The side of the wall that the hook is not on comes first.
			var turn := (i + 1) / 2 * (1 if i % 2 else -1) * TAU / AROUND
			asides.append(inward.rotated(Vector3.UP, turn) * ring)
	if _normal.y < -FLAT:  # under a slab: its edge is where the player comes from
		var back := ((from - hook) * Vector3(1, 0, 1)).normalized()
		for far in BACKS:
			asides.append(back * far)
	var found: Array[Vector3] = []
	for aside in asides:
		var over := hook + aside + Vector3.UP * (0.6 if _normal.y > FLAT else rise)
		var ground := _ray(space, over, Vector3(over.x, hook.y - 0.25, over.z))
		if ground.is_empty() or ground.normal.y < FLAT:
			continue
		var spot: Vector3 = ground.position + Vector3.UP * 0.03
		if not found.any(spot.is_equal_approx) and _fits(space, ground.position):
			found.append(spot)
	return found


func _way_to(space: PhysicsDirectSpaceState3D, from: Vector3, spot: Vector3) -> Array[Vector3]:
	var over := spot + Vector3.UP * LIFT
	if _is_free(space, from, over):
		return [over, spot]
	var back := (from - spot) * Vector3(1, 0, 1)
	var sides: Array[Vector3] = [back.normalized()]
	var out := Vector3(_normal.x, 0, _normal.z)
	if out.length() > 0.3:
		sides.push_front(out.normalized())
	for side in sides:
		for far in BACKS:
			var edge := over + side * far
			if not _is_free(space, edge, over):
				break
			if _is_free(space, from, edge):
				return [edge, over, spot]
	for side in sides:  # straight up first, then over
		for far in BACKS:
			var edge := over + side * far
			var below := Vector3(edge.x, from.y + 0.1, edge.z)
			if not _is_free(space, edge, over):
				break
			if _is_free(space, below, edge) and _is_free(space, from + Vector3.UP * 0.1, below):
				return [below, edge, over, spot]
	return []


func _is_free(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3) -> bool:
	for height in LINES:  # cheap, and mostly enough to say no
		if _ray(space, from + Vector3.UP * height, to + Vector3.UP * height):
			return false
	var query := _body_at(from)
	query.motion = to - from
	return space.cast_motion(query)[0] >= 1.0


func _fits(space: PhysicsDirectSpaceState3D, at: Vector3) -> bool:
	return space.intersect_shape(_body_at(at + Vector3.UP * 0.03), 1).is_empty()


## A little slimmer than the player, and off the ground that the feet stand on.
func _body_at(feet: Vector3) -> PhysicsShapeQueryParameters3D:
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _body
	query.transform.origin = feet + Vector3.UP * 0.94
	query.collision_mask = SOLID
	return query


func _ray(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3) -> Dictionary:
	return space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, SOLID))
