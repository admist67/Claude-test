extends Rocket
## The small charge in its nose opens the first wall, the rocket flies in through the hole and blows
## up in the room behind it.

## Metres it flies on behind the wall, and how thick a wall may be: in anything thicker it blows up
## as deep as it got.
const FREE := 2.3
const THICK := 0.75
const WIDE := 0.24
const BORES := 26000.0
## Kilograms that push out what it hits, and what a barrel feels of it.
const MASS := 9.0
const HEATS := 1200.0
const MEETINGS := 6
## A thing no deeper than this is a fence: it goes through, but there is no room behind.
const FLAT := 0.5
const FENCES := 3
## So deep in a house without having met a wall it came through a door: under a roof it blows up on
## the first thing in its way.
const INDOORS := 3.3
const ROOFS := 14.0
## Between four walls the blast has nowhere to go: so many gusts, so many of them each tick, push out
## what they meet within so many metres.
const GUSTS := 15
const AT_ONCE := 5
const FAR := 5.5
const GUST := 7500.0
const LEFT := 0.35
const BROAD := 1.0
const SHOVE := 9.0
## The turn from one to the next that spreads them evenly, and how high the first and the last go.
const TURN := 2.39996
const LOW := -0.15
const HIGH := 0.95

var _from := Vector3.INF
var _left := BORES
var _wall := Vector3.INF
var _to_go := INF
var _fences := 0
var _gusts := -1


func _physics_process(delta: float) -> void:
	if _gusts >= 0:
		_push_out()
		return
	if _from == Vector3.INF:
		_from = global_position
	_burn(delta)
	var left := delta
	for meeting in MEETINGS:
		var before := global_position
		var way := velocity.normalized()
		var hit := _advance(left)
		var run := before.distance_to(hit.position if hit else global_position)
		if run >= _to_go:
			_burst(before + way * _to_go)
			return
		_to_go -= run
		if hit.is_empty():
			break
		left = maxf(left - run / velocity.length(), 0.0)
		if not _open(hit, way):
			_burst(hit.position - way * 0.1)
			return
		global_position = hit.position
	if _age > LIFE:
		_burst(global_position)


## Makes a hole here. Returns false where it has to blow up.
func _open(hit: Dictionary, way: Vector3) -> bool:
	if demolition.dent(hit, HEATS) or hit.collider:
		return false
	var met := demolition.ride(hit).get("structure") as Structure
	if met == null:
		return false
	if _wall == Vector3.INF:
		if _is_indoors(met.box, hit.position, way):
			_wall = hit.position
			return false
		if _fences < FENCES and _is_fence(met.blueprint):
			_fences += 1
		else:
			_wall = hit.position
	elif _wall.distance_to(hit.position) > THICK:
		return false
	var stuff := demolition.material_at(hit)
	_left = demolition.bore(hit, way * minf(velocity.length(), 30.0), MASS, WIDE, _left)
	_passed.append(hit.rid)
	if _left <= 0.0:
		return false
	if _wall != Vector3.INF:
		_to_go = FREE
	demolition.fx.dust(stuff, hit.position, -way * 2.0, 0.7, 3)
	demolition.fx.ricochet(hit.position, -way * 0.6)
	return true


func _burst(at: Vector3) -> void:
	if _wall == Vector3.INF:
		super(at)
		return
	visible = false
	global_position = at
	_explode(at)
	_gusts = 0


func _push_out() -> void:
	var power := Tuning.value("blast")
	var space := get_world_3d().direct_space_state
	for i in AT_ONCE:
		var which := _gusts * 4 % GUSTS  # neighbours do not go in the same tick
		var rise := lerpf(LOW, HIGH, (which + 0.5) / GUSTS)
		var way := Vector3.RIGHT.rotated(Vector3.UP, which * TURN) * sqrt(1.0 - rise * rise)
		way.y = rise
		_gusts += 1
		var ray := PhysicsRayQueryParameters3D.create(
			global_position, global_position + way * FAR, Structure.LAYER
		)
		var hit := space.intersect_ray(ray)
		if hit:
			var share := lerpf(1.0, LEFT, global_position.distance_to(hit.position) / FAR)
			demolition.strike(hit, way, GUST * power * share, BROAD, SHOVE * share, true)
	if _gusts >= GUSTS:
		queue_free()


func _is_indoors(box: AABB, at: Vector3, way: Vector3) -> bool:
	var door: Variant = box.intersects_segment(_from, at)
	if box.has_point(_from) or door == null or at.distance_to(door) < INDOORS:
		return false
	var here := at - way * 0.5
	var over := PhysicsRayQueryParameters3D.create(
		here, here + Vector3.UP * ROOFS, Structure.LAYER, _passed
	)
	return not get_world_3d().direct_space_state.intersect_ray(over).is_empty()


func _is_fence(plan: Blueprint) -> bool:
	var size := AABB(plan.center[0], Vector3.ZERO)
	for middle in plan.center:
		size = size.expand(middle)
	return minf(size.size.x, size.size.z) < FLAT
