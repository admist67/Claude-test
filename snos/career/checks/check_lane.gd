class_name CheckLane
extends Check
## The target has to fall into the marked strip: enough of it inside when it comes down is enough,
## even if something rolls away afterwards. It has missed once everything lies still.

## Seconds without movement after which it counts as fallen, and what still counts as still.
const RESTS := 1.2
## The same for what has come to rest up on a roof. It is longer than a chimney leans slowly.
const HANGS := 5.0
const STILL := 0.25
## Pieces lighter than this part of the target may go on rolling: they change nothing.
const CRUMBS := 0.01
## Metres: what fell has come down when its middle is lower than this.
const LANDED := 4.5

var _lane: Lane.Strip
var _spared: Array[Structure] = []
var _calm := 0.0
var _looked := 0.0


func _begin() -> void:
	_lane = Lane.Strip.new(_foreman.order.lane)
	_spared = Order.find(_site, line.get("spared", []))
	notch = line.need
	count = percent(0.0)
	_looked = _site.clock()


func look() -> void:
	if state != State.OPEN:
		return
	var passed := _site.clock() - _looked
	_looked = _site.clock()
	for one in _spared:
		if one.lost_mass > one.total_mass * line.get("scratch", 0.03):
			state = State.LOST
			return
	var target := _targets[0]
	if target.lost_mass < target.total_mass * line.down:
		return
	var inside := 0.0
	var all := 0.0
	var height := 0.0
	var moves := false
	var crumb := target.total_mass * CRUMBS
	for debris in _site.pieces_of(target):
		all += debris.mass
		height += debris.mass * debris.now.origin.y
		inside += debris.mass * _lane.share_of(debris)
		moves = moves or (debris.mass > crumb and not debris.frozen and not _is_still(debris))
	part = inside / maxf(all, 1.0)
	count = percent(part)
	_calm = 0.0 if moves else _calm + passed
	if part >= line.need and height < LANDED * all:
		state = State.MET
	elif _calm >= (RESTS if height < LANDED * all else HANGS):
		state = State.LOST


func _is_still(debris: Debris) -> bool:
	return debris.velocity.length() < STILL
