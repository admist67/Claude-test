class_name OrderHud
extends Control
## Everything an order puts on the glass while it is being worked on.

const TOP := 20.0

## Of a hidden thing nearby, see Search.
var find := FindChip.new()

var _plate := OrderPlate.new()
var _markers := Markers.new()


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_markers.set_anchors_preset(PRESET_FULL_RECT)
	add_child(_markers)
	add_child(_plate)
	add_child(find)
	resized.connect(_put_plate)
	_put_plate()


func start(foreman: Foreman) -> void:
	visible = true
	_markers.clear()
	_plate.start(foreman)
	_put_plate()
	tell(foreman)


func stop() -> void:
	visible = false


## A few times a second.
func tell(foreman: Foreman) -> void:
	_plate.tell(foreman)
	var extra := PackedVector3Array()
	if foreman.goal.state != Check.State.LOST and foreman.order.each == 0:
		for check in foreman.bonuses:
			if check.line.has("targets"):
				extra.append_array(check.marks())
	_markers.tell(foreman.goal.marks(), extra)


## The goal is reached: it may be handed over, or one goes on for the bonuses.
func win() -> void:
	Feel.play(self, &"goal")
	Settings.buzz(80, 0.8)
	_plate.shout()


func lose(why: String) -> void:
	Feel.play(self, &"miss")
	Settings.buzz(120, 0.6)
	_plate.complain(why)


func praise() -> void:
	Feel.play(self, &"bonus")
	Settings.buzz(40, 0.5)


func _put_plate() -> void:
	_plate.position = Vector2(roundf((size.x - OrderPlate.WIDE) * 0.5), TOP)
	find.position = _plate.position + Vector2.DOWN * (_plate.depth() + OrderPlate.GAP)
