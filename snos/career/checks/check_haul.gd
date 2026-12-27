class_name CheckHaul
extends Check
## Of every target the share `need` has to lie in the marked square, in whatever pieces; with
## `whole` only its biggest piece counts. With `piece`, a box in the space of the building, it is
## about what that box holds and not about all of the target.

const STILL := 0.6
## Pieces lighter than this part of the whole are not worth a rope.
const SCRAPS := 0.08

var _square: Lane.Strip
var _far := 1.0
var _at := Vector3.ZERO
## What of the last target lies in the square.
var _share := 0.0
## Empty if everything counts.
var _piece := AABB()


func _begin() -> void:
	_square = Lane.Strip.new(_foreman.order.lane)
	_piece = line.get("piece", AABB())
	_at = _home(_targets[0])
	_far = maxf(_square.away(_at), 1.0)
	_tell(0)


func look() -> void:
	if state == State.MET:
		return
	var there := 0
	var nearest := INF
	for one in _targets:
		var all := one.total_mass
		var stands := all - one.lost_mass
		if _piece:
			all = _held(one, PackedInt32Array(range(one.center.size())), false)
			stands = _held(one, PackedInt32Array(range(one.center.size())), true)
		var inside := 0.0
		var left_over := stands
		var most := 0.0
		var biggest: Debris
		# The heaviest that is still to be brought, and where it is.
		var waits := stands
		var next := _home(one)
		for debris in _site.pieces_of(one):
			var weight := _weigh(debris)
			var is_in := _square.has(_place_of(debris))
			if weight > most:
				most = weight
				biggest = debris
			if weight > waits and not is_in:
				waits = weight
				next = _place_of(debris)
			if is_in and _is_still(debris) and not line.has("whole"):
				inside += weight
			if is_in or weight > all * SCRAPS:
				left_over += weight
		if biggest == null:  # nobody has touched it yet
			nearest = _come_near(_home(one), nearest)
			continue
		if line.has("whole"):
			left_over = maxf(stands, most)
			if _square.has(_place_of(biggest)) and _is_still(biggest):
				inside = most
		if left_over < all * line.need:
			state = State.LOST
			return
		_share = inside / all
		if _share >= line.need:
			there += 1
		else:
			nearest = _come_near(next if waits > 0.0 else _place_of(biggest), nearest)
	if there == _targets.size():
		state = State.MET
	_tell(there)


## The thing itself, and the square.
func marks() -> PackedVector3Array:
	if state != State.OPEN:
		return PackedVector3Array()
	return PackedVector3Array([_at + Vector3.UP * 1.8, _square.middle() + Vector3.UP * 1.2])


func _come_near(at: Vector3, nearest: float) -> float:
	var away := _square.away(at)
	if away < nearest:
		_at = at
	return minf(away, nearest)


func _is_still(debris: Debris) -> bool:
	return debris.frozen or debris.velocity.length() < STILL


## Where it is as long as nobody has touched it.
func _home(one: Structure) -> Vector3:
	return one.place * _piece.get_center() if _piece else one.middle


func _place_of(debris: Debris) -> Vector3:
	return debris.carry(_home(debris.structure)) if _piece else debris.now.origin


func _weigh(debris: Debris) -> float:
	return _held(debris.structure, debris.shards, false) if _piece else debris.mass


## Kilograms of these shards that have their place in the box.
func _held(one: Structure, shards: PackedInt32Array, only_standing: bool) -> float:
	var weight := 0.0
	for shard in shards:
		if only_standing and one.group[shard] != 0:
			continue
		if _piece.has_point(one.place_back * one.center[shard]):
			weight += one.graph.mass[shard]
	return weight


func _tell(there: int) -> void:
	var away := 0.0 if state == State.MET else _square.away(_at)
	if _targets.size() > 1:
		part = there / float(_targets.size())
		count = "%d из %d" % [there, _targets.size()]
	else:
		part = clampf(1.0 - away / _far, 0.0, 1.0)
		count = "%d м" % ceili(away) if away > 0.0 else percent(_share)
