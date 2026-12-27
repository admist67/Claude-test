class_name CheckOnly
extends Check
## Nothing but one tool, `tool`, or one modification, `mod`, may be used until the goal is reached,
## or anything except some tools and modifications, `not`.


func _begin() -> void:
	state = State.HOLDS


func look() -> void:
	if state == State.HOLDS and _foreman.goal.state == State.MET:
		state = State.MET


func struck(by: PlayerTool) -> void:
	if state == State.HOLDS and by and _foreman.goal.state != State.MET and not _is_allowed(by):
		state = State.LOST


func _is_allowed(by: PlayerTool) -> bool:
	if line.has("mod"):
		return by.mod == line.mod
	if line.has("tool"):
		return by.id == line.tool
	return by.mod == &"iron" or (by.id not in line.not and by.mod not in line.not)
