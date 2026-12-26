class_name CheckEach
extends Check
## So many of the targets have to be down, each at least by the share `down`. What is gone before
## the work begins does not count. The bar is as long as all there are, and once enough are down the
## number counts them, too: one may go on.

## So many are down.
var done := 0


func _begin() -> void:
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


func _all_there_are() -> int:
	return maxi(_targets.size(), line.need)
