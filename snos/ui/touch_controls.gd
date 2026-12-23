class_name TouchControls
extends Control
## Fingers on the glass: joystick anywhere on the left, looking by swipes on the right, round
## buttons. Handles every finger itself, so walking, looking and striking work together.

signal looked(moved: Vector2)
signal pressed(action: StringName)
signal released(action: StringName)

const REACH := 105.0
const DEAD := 0.12
const STRIP_RADIUS := 44.0
const STRIP_STEP := 104.0
## The strip of tools stays between the joystick and the jump button: so far from either side.
const STRIP_LEFT := 330.0
const STRIP_RIGHT := 400.0

## Where the joystick points, x right and y back, up to 1.
var stick := Vector2.ZERO
## Touches inside these controls belong to them.
var covered: Array[Control] = []

var _stick_finger := -1
var _stick_center := Vector2.ZERO
var _look_finger := -1
var _strip_count := 0
var _buttons: Dictionary[StringName, Dictionary] = {}
var _held: Dictionary[int, StringName] = {}
# Drawn once and then only moved: a thumb on the glass moves them every frame.
var _ring := _drawing(
	func(ring: Control) -> void:
		ring.draw_circle(Vector2.ZERO, REACH, Color(0.10, 0.07, 0.05, 0.28))
		ring.draw_arc(Vector2.ZERO, REACH, 0, TAU, 64, Color(1, 0.93, 0.82, 0.45), 2.5, true)
)
var _knob := _drawing(
	func(knob: Control) -> void: knob.draw_circle(Vector2.ZERO, 42.0, Color(1, 0.93, 0.82, 0.55))
)


func _ready() -> void:
	add_child(_ring)
	_ring.add_child(_knob)
	resized.connect(_show_stick)
	_show_stick()


func _drawing(paint: Callable) -> Control:
	var node := Control.new()
	node.mouse_filter = Control.MOUSE_FILTER_IGNORE
	node.draw.connect(paint.bind(node))
	return node


func _show_stick() -> void:
	var at_rest := _stick_finger < 0
	_ring.position = Vector2(200, size.y - 190) if at_rest else _stick_center
	_ring.modulate.a = 0.45 if at_rest else 1.0
	_knob.position = stick * REACH * 0.8


## `corner` 1 counts the offset from the right bottom, 0 from the right top.
func add_button(
	action: StringName, icon: Texture2D, offset: Vector2, radius: float, low := true
) -> void:
	_buttons[action] = {
		"icon": icon,
		"offset": offset,
		"radius": radius,
		"low": low,
		"shown": true,
		"note": "",
		"lit": false
	}
	queue_redraw()


## A row of small buttons at the bottom middle: one touch takes a tool.
func add_strip(actions: Array[StringName], icons: Array[Texture2D]) -> void:
	for i in actions.size():
		add_button(actions[i], icons[i], Vector2.ZERO, STRIP_RADIUS)
		_buttons[actions[i]].slot = i
	_strip_count = actions.size()


func change_button(action: StringName, change: Dictionary) -> void:
	_buttons[action].merge(change, true)
	queue_redraw()


func let_go() -> void:
	for finger: int in _held.keys():
		_end(finger)
	_stick_finger = -1
	_look_finger = -1
	stick = Vector2.ZERO
	_show_stick()
	queue_redraw()


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	# The controls are moved away from the camera cutout, the finger must be too.
	event = make_input_local(event)
	if event is InputEventScreenTouch:
		if event.pressed:
			_begin(event.index, event.position)
		else:
			_end(event.index)
	elif event is InputEventScreenDrag:
		if event.index == _stick_finger:
			var pull: Vector2 = (event.position - _stick_center) / REACH
			stick = pull.limit_length(1.0) if pull.length() > DEAD else Vector2.ZERO
			if pull.length() > 1.4:  # the base follows a thumb that slid away
				_stick_center = event.position - pull.normalized() * REACH * 1.4
			_show_stick()
		elif event.index == _look_finger:
			looked.emit(event.relative)
		elif _held.get(event.index, &"") == &"use":
			looked.emit(event.relative)


func _begin(finger: int, at: Vector2) -> void:
	for control in covered:
		if (
			control.is_visible_in_tree()
			and control.get_global_rect().has_point(global_position + at)
		):
			return
	for action in _buttons:
		var button := _buttons[action]
		if button.shown and at.distance_to(_place(button)) < _radius(button) * 1.15:
			_held[finger] = action
			pressed.emit(action)
			queue_redraw()
			return
	if at.x < size.x * 0.42 and _stick_finger < 0:
		_stick_finger = finger
		_stick_center = at
	elif at.x >= size.x * 0.42 and _look_finger < 0:
		_look_finger = finger
	_show_stick()


func _end(finger: int) -> void:
	if finger == _stick_finger:
		_stick_finger = -1
		stick = Vector2.ZERO
	elif finger == _look_finger:
		_look_finger = -1
	elif _held.has(finger):
		var action := _held[finger]
		_held.erase(finger)
		released.emit(action)
	_show_stick()
	queue_redraw()


## Middle of a button of the strip, counted from 0.
func strip_place(slot: int) -> Vector2:
	var middle := size.x * 0.5
	if _strip_count * STRIP_STEP > size.x - STRIP_RIGHT - STRIP_LEFT:
		middle = (STRIP_LEFT + size.x - STRIP_RIGHT) * 0.5
	return Vector2(middle + (slot - (_strip_count - 1) * 0.5) * _strip_step(), size.y - 62.0)


func _strip_step() -> float:
	var room := size.x - STRIP_RIGHT - STRIP_LEFT
	return minf(STRIP_STEP, room / maxf(_strip_count, 1.0))


func _radius(button: Dictionary) -> float:
	return minf(button.radius, _strip_step() * 0.45) if button.has("slot") else button.radius


func _place(button: Dictionary) -> Vector2:
	if button.has("slot"):
		return strip_place(button.slot)
	var offset: Vector2 = button.offset
	return Vector2(size.x - offset.x, size.y - offset.y if button.low else offset.y)


func _draw() -> void:
	draw_circle(size * 0.5, 5.0, Color(0.10, 0.07, 0.05, 0.5))
	draw_circle(size * 0.5, 3.0, Color(1, 0.96, 0.9, 0.9))
	var font := get_theme_default_font()
	for action in _buttons:
		var button := _buttons[action]
		if not button.shown:
			continue
		var at := _place(button)
		var radius: float = _radius(button)
		var held := _held.values().has(action)
		var fill := Color(0.10, 0.07, 0.05, 0.42)
		if button.lit:
			fill = Color(0.86, 0.45, 0.12, 0.75)
		if held:
			fill = Color(1.0, 0.66, 0.28, 0.75)
		draw_circle(at, radius, fill)
		draw_arc(at, radius, 0, TAU, 64, Color(1, 0.93, 0.82, 0.5), 2.5, true)
		var half := Vector2.ONE * radius * 0.56
		draw_texture_rect(
			button.icon, Rect2(at - half, half * 2.0), false, Color(1, 0.96, 0.9, 0.95)
		)
		if button.get("wait", 0.0) > 0.0:
			draw_arc(
				at, radius, -PI / 2, -PI / 2 + TAU * button.wait, 48, Color(1, 0.6, 0.2), 7, true
			)
		if button.note:
			var spot := at + Vector2(radius * 0.7, -radius * 0.7)
			draw_circle(spot, 19.0, Color(0.86, 0.30, 0.10))
			draw_string(
				font, spot + Vector2(-19, 8), button.note, HORIZONTAL_ALIGNMENT_CENTER, 38, 23
			)
