extends Control
## Floating stick on the left part of the screen, look drag on the right part.
## The stick presses the move_* actions with strength: the player reads keys and touch alike.
## Raw touch events by finger index: both thumbs work at once, in any order.

signal look(relative: Vector2)

const LEFT_PART := 0.45  # share of the screen width that belongs to the stick
const RADIUS := 90.0  # px at the 1280x720 base size
const DEADZONE := 0.15
const BASE_COL := Color("141830a0")
const RING_COL := Color("2f3763")
const KNOB_COL := Color("7be0b5")

var _stick_id := -1
var _look_id := -1
var _center := Vector2.ZERO
var _knob := Vector2.ZERO


## Stick offset as a vector of length 0..1; zero inside the dead zone.
static func stick_vector(
	center: Vector2, touch: Vector2, radius: float, deadzone: float
) -> Vector2:
	var v := (touch - center) / radius
	if v.length() > 1.0:
		v = v.normalized()
	if v.length() < deadzone:
		return Vector2.ZERO
	return v


func _input(event: InputEvent) -> void:
	var t := event as InputEventScreenTouch
	if t:
		if t.pressed and t.position.x < size.x * LEFT_PART and _stick_id == -1:
			_stick_id = t.index
			_center = t.position
			_knob = t.position
		elif t.pressed and _look_id == -1:
			_look_id = t.index
		elif not t.pressed and t.index == _stick_id:
			_stick_id = -1
			_apply(Vector2.ZERO)
		elif not t.pressed and t.index == _look_id:
			_look_id = -1
		queue_redraw()
		return
	var d := event as InputEventScreenDrag
	if d and d.index == _stick_id:
		_knob = d.position
		_apply(stick_vector(_center, d.position, RADIUS, DEADZONE))
		queue_redraw()
	elif d and d.index == _look_id:
		look.emit(d.relative)


func _apply(v: Vector2) -> void:
	_press("move_left", -v.x)
	_press("move_right", v.x)
	_press("move_forward", -v.y)
	_press("move_back", v.y)


func _press(action: StringName, strength: float) -> void:
	if strength > 0.0:
		Input.action_press(action, strength)
	else:
		Input.action_release(action)


func _draw() -> void:
	var active := _stick_id != -1
	var c := _center if active else Vector2(170.0, size.y - 150.0)
	var k := c + stick_vector(c, _knob, RADIUS, 0.0) * RADIUS if active else c
	draw_circle(c, RADIUS, BASE_COL)
	draw_arc(c, RADIUS, 0.0, TAU, 48, RING_COL, 3.0, true)
	draw_circle(k, 34.0, KNOB_COL if active else Color(KNOB_COL, 0.45))
