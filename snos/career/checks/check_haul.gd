class_name CheckHaul
extends Check
## Of every target the share `need` has to lie in the marked square, in whatever pieces; with
## `whole` only its biggest piece counts.

const STILL := 0.6
## Pieces lighter than this part of the whole are not worth a rope.
const SCRAPS := 0.08

var _square: Lane.Strip
var _far := 1.0
var _at := Vector3.ZERO
## What of the last target lies in the square.
var _share := 0.0


func _begin() -> void:
	_square = Lane.Strip.new(_foreman.order.lane)
	_far = maxf(_square.away(_targets[0].middle), 1.0)
	_at = _targets[0].middle
	_tell(0)


func look() -> void:
	if state == State.MET:
		return
	var there := 0
	var nearest := INF
	for one in _targets:
		var inside := 0.0
		var stands := one.total_mass - one.lost_mass
		var left_over := stands
		var biggest: Debris
		for debris in _site.pieces_of(one):
			if biggest == null or debris.mass > biggest.mass:
				biggest = debris
			var is_in := _square.has(debris.now.origin)
			if is_in and _is_still(debris) and not line.has("whole"):
				inside += debris.mass
			if is_in or debris.mass > one.total_mass * SCRAPS:
				left_over += debris.mass
		if biggest == null:  # nobody has touched it yet
			nearest = _come_near(one.middle, nearest)
			continue
		if line.has("whole"):
			left_over = maxf(stands, biggest.mass)
			if _square.has(biggest.now.origin) and _is_still(biggest):
				inside = biggest.mass
		if left_over < one.total_mass * line.need:
			state = State.LOST
			return
		_share = inside / one.total_mass
		if _share >= line.need:
			there += 1
		else:
			var at := one.middle if stands > biggest.mass else biggest.now.origin
			nearest = _come_near(at, nearest)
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


func _tell(there: int) -> void:
	var away := _square.away(_at)
	if _targets.size() > 1:
		part = there / float(_targets.size())
		count = "%d из %d" % [there, _targets.size()]
	else:
		part = clampf(1.0 - away / _far, 0.0, 1.0)
		count = "%d м" % ceili(away) if away > 0.0 else percent(_share)
