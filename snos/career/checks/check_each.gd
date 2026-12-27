class_name CheckEach
extends Check
## So many of the targets have to be down, each at least by the share `down`. What is gone before
## the work begins does not count. The bar is as long as all there are, and once enough are down the
## number counts them, too: one may go on. With `once` all of them have to come down after one blow.

## So many are down.
var done := 0
## The share of those that have one of their own, see Order.
var _shares: Dictionary[Structure, float] = {}


func _begin() -> void:
	for name: Array in line.get("targets", _foreman.order.targets):
		if name.size() > 3:
			_shares[Order.find(_site, [name])[0]] = name[3]
	_targets = _targets.filter(func(one: Structure) -> bool: return not _is_down(one))
	notch = line.need / float(_all_there_are())
	look()


func look() -> void:
	done = 0
	for one in _targets:
		if _is_down(one):
			done += 1
	part = done / float(_all_there_are())
	if done >= line.need:
		state = State.MET
	var out_of: int = line.need
	if state == State.MET or line.has("all"):
		out_of = _all_there_are()
	count = "%d из %d" % [done, out_of]


## The blow before took some of them, but not all.
func struck(_by: PlayerTool) -> void:
	if line.has("once") and state == State.OPEN and done > 0:
		state = State.LOST


func _is_down(one: Structure) -> bool:
	return one.lost_mass >= one.total_mass * _shares.get(one, line.get("down", 0.5))


func _all_there_are() -> int:
	return maxi(_targets.size(), line.need)
