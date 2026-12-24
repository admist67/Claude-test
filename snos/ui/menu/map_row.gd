class_name MapRow
extends Control
## The maps side by side. The chosen one is bigger; swiping, tapping or a gamepad choose another.
## A row that fits on the screen stands in the middle, a longer one slides along.

signal chosen_one(index: int)
## Pressed on the card itself with a gamepad or a keyboard.
signal accepted

const GAP := 26.0
## Of the height for the chosen card: how high the others are.
const SMALLER := 0.8
const WIDE := 1.72
const SLOP := 14.0
const FLICK := 60.0
const PULL := 11.0

var tiles: Array[MapTile] = []
var index := 0

## Where the row is looking, in cards; follows `index` or the thumb.
var _at := 0.0
var _held := false
var _dragging := false
var _from := 0.0
var _pressed := Vector2.ZERO
var _speed := 0.0


func _init() -> void:
	clip_contents = false


func show_cards(cards: Array[MapCard]) -> void:
	for i in cards.size():
		var tile := MapTile.new(cards[i], i + 1)
		tile.focus_entered.connect(choose.bind(i))
		tiles.append(tile)
		add_child(tile)
	for i in tiles.size():
		tiles[i].focus_neighbor_left = tiles[maxi(i - 1, 0)].get_path()
		tiles[i].focus_neighbor_right = tiles[mini(i + 1, tiles.size() - 1)].get_path()


## `at_once` leaves out the slide.
func choose(which: int, at_once := false) -> void:
	which = clampi(which, 0, tiles.size() - 1)
	var other := which != index
	index = which
	if at_once:
		_at = index
	if other or at_once:
		chosen_one.emit(index)


func _process(delta: float) -> void:
	delta = minf(delta / Engine.time_scale, 0.05)
	if not _held:
		_at = lerpf(_at, index, 1.0 - exp(-PULL * delta))
		if absf(_at - index) < 0.001:
			_at = index
	_lay_out()


func _lay_out() -> void:
	var small := Vector2(size.y * SMALLER * WIDE, size.y * SMALLER)
	var big := Vector2(size.y * WIDE, size.y)
	var all := small.x * (tiles.size() - 1) + big.x + GAP * (tiles.size() - 1)
	var x := (size.x - all) * 0.5
	if all > size.x:
		# The chosen one goes to the middle, but the row never leaves a hole at its ends.
		x = clampf(size.x * 0.5 - _at * (small.x + GAP) - big.x * 0.5, size.x - all, 0.0)
	for i in tiles.size():
		var near := clampf(1.0 - absf(i - _at), 0.0, 1.0)
		var box := small.lerp(big, near)
		var tile := tiles[i]
		if not is_equal_approx(tile.chosen, near):
			tile.chosen = near
		tile.position = Vector2(x, size.y - box.y)
		tile.size = box
		x += box.x + GAP


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_hold(event.position)
		elif _held:
			_let_go(event.position)
		accept_event()
	elif event is InputEventMouseMotion and _held:
		_drag(event.position, event.relative.x)
		accept_event()


func _hold(at: Vector2) -> void:
	_held = true
	_dragging = false
	_pressed = at
	_from = _at
	_speed = 0.0


func _drag(at: Vector2, moved: float) -> void:
	if absf(at.x - _pressed.x) > SLOP:
		_dragging = true
	if not _dragging:
		return
	var step := size.y * SMALLER * WIDE + GAP
	_at = clampf(_from - (at.x - _pressed.x) / step, -0.3, tiles.size() - 0.7)
	_speed = lerpf(_speed, -moved / step, 0.5)


func _let_go(at: Vector2) -> void:
	_held = false
	if _dragging:
		var next := roundi(_at)
		# A short quick flick is meant for the next card, even if the thumb did not get far.
		if next == index and absf(at.x - _pressed.x) > FLICK and (_at - _from) * _speed > 0.0:
			next += int(signf(_speed))
		_pick(next)
		return
	for i in tiles.size():
		if Rect2(tiles[i].position, tiles[i].size).has_point(at):
			_pick(i)


func _pick(which: int) -> void:
	which = clampi(which, 0, tiles.size() - 1)
	if which != index:
		Feel.play(self, &"tap")
		Settings.buzz(12, 0.35)
	tiles[which].grab_focus(true)
	choose(which)


func _unhandled_key_input(event: InputEvent) -> void:
	_accept(event)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventJoypadButton:
		_accept(event)


func _accept(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_accept") and tiles.size() > index and tiles[index].has_focus():
		get_viewport().set_input_as_handled()
		accepted.emit()
