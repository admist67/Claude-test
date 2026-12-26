class_name CheckOutside
extends Check
## The player may not set foot in the marked area before the goal is reached.

## x and z.
var _area: Rect2


func _begin() -> void:
	_area = Rect2(line.area[0], line.area[1], line.area[2], line.area[3])
	state = State.HOLDS


func look() -> void:
	var at := _foreman.player.global_position
	if _foreman.goal.state == State.MET:
		state = State.MET
	elif _area.has_point(Vector2(at.x, at.z)):
		state = State.LOST
