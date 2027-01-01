class_name TouchControls
extends Control
## Fingers on the glass: joystick anywhere on the left, looking by swipes on the right, round
## buttons under the thumb, small plates for the rest. Handles every finger itself, so walking,
## looking and striking work together.

signal looked(moved: Vector2)
signal pressed(action: StringName)
signal released(action: StringName)

## The mark in the middle: a dot, or the sight of a machine whose arm reaches there or not.
enum Sight { DOT, FAR, NEAR }

const REACH := 105.0
const DEAD := 0.12
const STRIP_RADIUS := 44.0
const STRIP_STEP := 104.0
## A strip with less room than this for a button stands in two rows.
const STRIP_LEAST := 74.0
const STRIP_ROW := 96.0
## The strip of tools stays between the joystick and the jump button: so far from either side.
const STRIP_LEFT := 330.0
const STRIP_RIGHT := 400.0
const PLATE_LETTERS := 46
const PLATE := Color(Look.INK, 0.62)
const RIM := Color(Look.BONE, 0.45)
const SIGN := Color(Look.BONE, 0.95)
const SIGHT_SIZE := 17.0

## Where the joystick points, x right and y back, up to 1.
var stick := Vector2.ZERO
## Touches inside these controls belong to them.
var covered: Array[Control] = []
## How much bigger than usual the buttons under the thumb are.
var bigger := 1.0:
	set(value):
		bigger = value
		_show_stick()
		queue_redraw()
## Striking with the left thumb, walking with the right one.
var mirrored := false:
	set(value):
		mirrored = value
		let_go()

var sight := Sight.DOT:
	set(value):
		if value != sight:
			sight = value
			queue_redraw()

var _stick_finger := -1
var _stick_center := Vector2.ZERO
var _look_finger := -1
var _strip_count := 0
var _buttons: Dictionary[StringName, Dictionary] = {}
var _held: Dictionary[int, StringName] = {}
# Drawn once and then only moved: a thumb on the glass moves them every frame.
var _ring := _drawing(
	func(ring: Control) -> void:
		ring.draw_circle(Vector2.ZERO, REACH, Color(Look.INK, 0.28))
		ring.draw_arc(Vector2.ZERO, REACH, 0, TAU, 64, RIM, 2.5, true)
)
var _knob := _drawing(
	func(knob: Control) -> void: knob.draw_circle(Vector2.ZERO, 42.0, Color(Look.BONE, 0.55))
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
	var rest := Vector2(size.x - 200.0 if mirrored else 200.0, size.y - 190.0)
	_ring.position = rest if at_rest else _stick_center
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


## A wide one with words, for what is seldom offered: `corner` is its own, from the right top.
func add_plate(
	action: StringName, words: String, icon: Texture2D, corner: Vector2, box: Vector2
) -> void:
	add_button(action, icon, corner, box.y * 0.5, false)
	_buttons[action].merge({"words": words, "box": box, "shown": false}, true)


## Small buttons at the bottom middle: one touch takes a tool. They replace the ones before.
func add_strip(actions: Array[StringName], icons: Array[Texture2D]) -> void:
	for action: StringName in _buttons.keys():
		if _buttons[action].has("slot"):
			_buttons.erase(action)
	for i in actions.size():
		add_button(actions[i], icons[i], Vector2.ZERO, STRIP_RADIUS)
		_buttons[actions[i]].slot = i
	_strip_count = actions.size()


func show_strip(on: bool) -> void:
	for action in _buttons:
		if _buttons[action].has("slot"):
			_buttons[action].shown = on
	queue_redraw()


func light_strip(slot: int) -> void:
	for action in _buttons:
		if _buttons[action].has("slot"):
			_buttons[action].lit = _buttons[action].slot == slot
	queue_redraw()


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
		if button.shown and _touches(button, at):
			_held[finger] = action
			pressed.emit(action)
			queue_redraw()
			return
	var from_side := size.x - at.x if mirrored else at.x
	if from_side < size.x * 0.42 and _stick_finger < 0:
		_stick_finger = finger
		_stick_center = at
	elif from_side >= size.x * 0.42 and _look_finger < 0:
		_look_finger = finger
	_show_stick()


func _touches(button: Dictionary, at: Vector2) -> bool:
	if button.has("words"):
		return _plate_of(button).grow(10.0).has_point(at)
	if button.has("square"):
		var away := (at - _place(button)).abs()
		return maxf(away.x, away.y) < _radius(button) * 1.12
	return at.distance_to(_place(button)) < _radius(button) * 1.15


func _plate_of(button: Dictionary) -> Rect2:
	var offset: Vector2 = button.offset
	return Rect2(Vector2(size.x - offset.x - button.box.x, offset.y), button.box)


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
	var row := slot / _in_a_row()
	var in_row := mini(_strip_count - row * _in_a_row(), _in_a_row())
	var x := _strip_middle() + (slot % _in_a_row() - (in_row - 1) * 0.5) * _strip_step()
	return Vector2(x, size.y - 62.0 - (_rows() - 1 - row) * STRIP_ROW)


## The middle of its upper edge, for words that belong to it.
func strip_top() -> Vector2:
	return Vector2(_strip_middle(), strip_place(0).y - STRIP_RADIUS)


## The middle of the screen if there is room for it, or else of what the thumbs leave.
func _strip_middle() -> float:
	var side := STRIP_RIGHT * maxf(bigger, 1.0)
	var middle := size.x * 0.5
	if _in_a_row() * STRIP_STEP > size.x - side - STRIP_LEFT:
		middle = (STRIP_LEFT + size.x - side) * 0.5
	return size.x - middle if mirrored else middle


func _room() -> float:
	return size.x - STRIP_RIGHT * maxf(bigger, 1.0) - STRIP_LEFT


func _rows() -> int:
	return 2 if _strip_count * STRIP_LEAST > _room() else 1


func _in_a_row() -> int:
	return maxi(ceili(_strip_count / float(_rows())), 1)


func _strip_step() -> float:
	return minf(STRIP_STEP, _room() / _in_a_row())


func _radius(button: Dictionary) -> float:
	if button.has("slot"):
		return minf(button.radius, _strip_step() * 0.46)
	return button.radius * (bigger if button.low else 1.0)


func _place(button: Dictionary) -> Vector2:
	if button.has("slot"):
		return strip_place(button.slot)
	var offset: Vector2 = button.offset
	if not button.low:
		return Vector2(size.x - offset.x, offset.y)
	offset *= bigger
	return Vector2(offset.x if mirrored else size.x - offset.x, size.y - offset.y)


func _draw() -> void:
	draw_circle(size * 0.5, 5.0, Color(Look.INK, 0.5))
	draw_circle(size * 0.5, 3.0, Look.ORANGE if sight == Sight.NEAR else Color(Look.BONE, 0.9))
	if sight != Sight.DOT:
		_draw_sight()
	for action in _buttons:
		var button := _buttons[action]
		if button.shown:
			_draw_button(button, _held.values().has(action))


## Four corners round the place where the bucket will strike, close together when it gets there.
func _draw_sight() -> void:
	var near := sight == Sight.NEAR
	var half := SIGHT_SIZE if near else SIGHT_SIZE * 1.5
	var color := Look.ORANGE if near else Color(Look.BONE, 0.6)
	for way: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var corner := size * 0.5 + way * half
		var line := PackedVector2Array(
			[corner - Vector2(way.x * 9.0, 0), corner, corner - Vector2(0, way.y * 9.0)]
		)
		draw_polyline(line, Color(Look.INK, 0.45), 6.0, true)
		draw_polyline(line, color, 3.0, true)


func _draw_plate(button: Dictionary, held: bool) -> void:
	var box := _plate_of(button)
	Plates.fill(self, box, Look.CUT, Look.EMBER if held else Look.ORANGE)
	Plates.line(self, box, Look.CUT, Color(Look.INK, 0.5), 2.0)
	var words: String = button.words
	var middle := box.get_center().y
	var icon := Rect2(box.position.x + 24.0, middle - 20.0, 40, 40)
	draw_texture_rect(button.icon, icon, false, Look.INK)
	var at := Vector2(icon.end.x, middle + PLATE_LETTERS * 0.36)
	var room := box.end.x - icon.end.x
	draw_string(Look.HEAD, at, words, HORIZONTAL_ALIGNMENT_CENTER, room, PLATE_LETTERS, Look.INK)


func _draw_button(button: Dictionary, held: bool) -> void:
	if button.has("words"):
		_draw_plate(button, held)
		return
	var at := _place(button)
	var radius := _radius(button)
	var fill := Look.ORANGE if held else Color(Look.ORANGE, 0.85) if button.lit else PLATE
	var ink := Look.INK if held or button.lit else SIGN
	if button.has("slot") or button.has("square") or not button.low:
		var box := Rect2(at - Vector2.ONE * radius, Vector2.ONE * radius * 2.0)
		Plates.fill(self, box, radius * 0.4, fill)
		Plates.line(self, box, radius * 0.4, RIM, 2.0)
	else:
		draw_circle(at, radius, fill)
		draw_arc(at, radius, 0, TAU, 64, RIM, 2.5, true)
	var half := Vector2.ONE * radius * 0.56
	draw_texture_rect(button.icon, Rect2(at - half, half * 2.0), false, ink)
	if button.get("wait", 0.0) > 0.0:
		var end: float = -PI / 2 + TAU * button.wait
		draw_arc(at, radius, -PI / 2, end, 48, Look.ORANGE, 8, true)
	if button.note:
		var spot := at + Vector2(radius * 0.7, -radius * 0.7)
		draw_circle(spot, 21.0, Look.BONE)
		draw_string(
			Look.HEAD,
			spot + Vector2(-21, 10),
			button.note,
			HORIZONTAL_ALIGNMENT_CENTER,
			42,
			30,
			Look.INK
		)
