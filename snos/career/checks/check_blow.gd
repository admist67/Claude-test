class_name CheckBlow
extends Check
## So much has to fall after one single blow: everything between two touches of the player.
## `parts` counts what falls anywhere, `share` weighs what the targets lose; with `single` it has to
## come from one of them alone. With `along` it only counts if the same blow does that much to the
## targets of the order, too.

var _need := 0.0
## What had fallen when the blow began, what has since, and the most that any blow has done.
var _before := 0.0
var _now := 0.0
var _best := 0.0
var _along: CheckBlow
## What every target had lost before the blow, for `single`.
var _befores := PackedFloat32Array()


func _begin() -> void:
	_need = line.parts if line.has("parts") else line.share
	if line.has("single"):
		for one in _targets:
			_befores.append(0.0)
	if line.has("along"):
		_along = CheckBlow.new()
		_along.line = line.along
		_along._site = _site
		_along._targets = Order.find(_site, _foreman.order.targets)
		_along._begin()
	_before = _fallen()
	_tell()


func struck(by: PlayerTool) -> void:
	_before = _fallen()
	for i in _befores.size():
		_befores[i] = _targets[i].lost_mass / _targets[i].total_mass
	if _along:
		_along.struck(by)


## Once it is met it goes on counting: the chain may not be over.
func look() -> void:
	_measure()
	if state != State.MET:
		if _is_enough():
			state = State.MET
		elif not _is_possible():
			state = State.LOST
	_tell()


func _measure() -> void:
	_now = _fallen() - _before if _befores.is_empty() else _most_of_one()
	_best = maxf(_best, _now)
	if _along:
		_along._measure()


## The most parts that one blow has brought down in this attempt.
func best() -> int:
	return int(_best)


func _is_enough() -> bool:
	return _now >= _need and (_along == null or _along._is_enough())


## Would it do if all that still stands fell now?
func _is_possible() -> bool:
	if line.has("single"):
		return _targets.any(
			func(one: Structure) -> bool: return one.lost_mass < one.total_mass * (1.0 - _need)
		)
	var stands := 1.0 - _lost_share()
	if line.has("parts"):
		stands = 0.0
		for one in _site.structures:
			stands += one.graph.standing.count(1)
			if _now + stands >= _need:
				break
	return _now + stands >= _need and (_along == null or _along._is_possible())


## The last blow for the bar, the best one once it is done.
func _tell() -> void:
	var shown := _best if state == State.MET else _now
	part = clampf(shown / _need, 0.0, 1.0)
	count = Money.number(int(shown)) if line.has("parts") else percent(shown)


func _most_of_one() -> float:
	var most := 0.0
	for i in _befores.size():
		most = maxf(most, _targets[i].lost_mass / _targets[i].total_mass - _befores[i])
	return most


func _fallen() -> float:
	if line.has("share"):
		return _lost_share()
	var fallen := 0
	for one in _site.structures:
		if one.lost_mass > 0.0:
			fallen += one.graph.standing.count(0)
	return fallen
