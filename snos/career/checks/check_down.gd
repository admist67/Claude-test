class_name CheckDown
extends Check
## So much of the targets has to come down.


func _begin() -> void:
	notch = line.need
	look()


func _is_down(one: Structure) -> bool:
	return one.lost_mass >= one.total_mass * line.need


func look() -> void:
	part = _lost_share()
	count = percent(part)
	if part >= line.need:
		state = State.MET
