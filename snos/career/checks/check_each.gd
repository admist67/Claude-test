class_name CheckEach
extends Check
## So many of the targets have to be down, each at least by the share `down`. What is gone before
## the work begins does not count.

## So many are down.
var done := 0


func _begin() -> void:
	_targets = _targets.filter(func(one: Structure) -> bool: return not _is_down(one))
	notch = line.need / float(_of())
	look()


func look() -> void:
	done = 0
	for one in _targets:
		if _is_down(one):
			done += 1
	part = minf(done / float(_of()), 1.0)
	count = "%d из %d" % [mini(done, _of()), _of()]
	if done >= line.need:
		state = State.MET


## Out of how many: those that are needed, or with `all` those that are there.
func _of() -> int:
	return maxi(_targets.size(), 1) if line.has("all") else line.need as int
