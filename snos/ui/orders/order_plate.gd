class_name OrderPlate
extends Control
## At the top while an order is being worked on: what is to be done, how far it is on a bar with a
## notch where the goal lies, and the two bonuses under it.

const WIDE := 540.0
const HIGH := 84.0
const BAR := 10.0
const CHIP := 40.0
const GAP := 8.0
const PLATE := 0.76
const FLASH := 3.0

var _task := ""
var _count := ""
var _part := 0.0
var _notch := 1.0
var _state := Check.State.OPEN
var _chips: Array[Dictionary] = []
var _missed := ""
## Roubles for the scrap so far: what one goes on for once the goal is reached.
var _scrap := 0
## Seconds for which it still shouts that the goal is reached.
var _flash := 0.0
var _tick: Texture2D = preload("res://ui/icons/check.svg")


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(WIDE, HIGH + GAP + CHIP)
	size = custom_minimum_size
	set_process(false)


func start(foreman: Foreman) -> void:
	_task = foreman.goal.text()
	_missed = ""
	_flash = 0.0
	_chips.clear()
	for check in [] if foreman.order.each else foreman.bonuses:
		_chips.append({"text": check.text(), "mark": TickRow.Mark.OPEN})
	_count = ""
	tell(foreman)
	queue_redraw()


## How far down it reaches: without bonuses there is nothing under it.
func depth() -> float:
	return HIGH if _chips.is_empty() else HIGH + GAP + CHIP


## A few times a second; draws only what is new.
func tell(foreman: Foreman) -> void:
	var goal := foreman.goal
	var scrap := Money.for_scrap(foreman.tonnes())
	var same := goal.count == _count and goal.part == _part and goal.state == _state
	same = same and (scrap == _scrap or goal.state != Check.State.MET)
	_scrap = scrap
	_count = goal.count
	_part = goal.part
	_notch = goal.notch
	_state = goal.state
	for i in _chips.size():
		var mark := TickRow.of(foreman.bonuses[i], goal)
		same = same and _chips[i].mark == mark
		_chips[i].mark = mark
	if not same:
		queue_redraw()


func shout() -> void:
	_flash = FLASH
	set_process(true)
	queue_redraw()


func complain(why: String) -> void:
	_missed = why
	queue_redraw()


func _process(delta: float) -> void:
	_flash -= delta / Engine.time_scale
	if _flash <= 0.0:
		set_process(false)
		queue_redraw()


func _draw() -> void:
	var shouts := _flash > 0.0
	var ink := Look.INK if shouts else Look.BONE
	draw_rect(Rect2(0, 0, WIDE, HIGH), Look.ORANGE if shouts else Color(Look.INK, PLATE))
	if shouts:
		_write("ЦЕЛЬ ВЫПОЛНЕНА", 18.0, WIDE - 36.0, Look.HEAD, 46, ink)
	elif _missed:
		_write(_missed.to_upper(), 18.0, WIDE - 36.0, Look.HEAD, 40, ink)
	else:
		_write_task(ink)
	_draw_bar(ink)
	var wide := (WIDE - GAP) * 0.5
	for i in _chips.size():
		_draw_chip(_chips[i], Rect2(i * (wide + GAP), HIGH + GAP, wide, CHIP))


func _write_task(ink: Color) -> void:
	var x := 18.0
	var number := Look.HEAD.get_string_size(_count, HORIZONTAL_ALIGNMENT_LEFT, -1, 46).x
	draw_string(
		Look.HEAD, Vector2(WIDE - 18.0 - number, 54), _count, HORIZONTAL_ALIGNMENT_LEFT, -1, 46, ink
	)
	var words := _task
	if _state == Check.State.MET:
		draw_texture_rect(_tick, Rect2(x, 18, 32, 32), false, Look.ORANGE)
		x += 42.0
		words = "Сдавайте или ломайте дальше"
		if _scrap:
			words += ", лом " + Money.plus(_scrap)
	_write(words, x, WIDE - number - 36.0 - x, Look.TEXT, 28, ink)


## Smaller letters rather than words that are cut off.
func _write(text: String, x: float, room: float, font: Font, high: int, ink: Color) -> void:
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, high).x
	var fits := mini(high, floori(high * room / maxf(wide, 1.0)))
	draw_string(font, Vector2(x, 38 + fits * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fits, ink)


func _draw_bar(ink: Color) -> void:
	var rail := Rect2(0, HIGH - BAR, WIDE, BAR)
	draw_rect(rail, Color(ink, 0.2))
	if _missed:
		Plates.hatch(self, rail, 20.0, 6.0, Look.ORANGE)
		return
	var full := Rect2(rail.position, Vector2(WIDE * clampf(_part, 0.0, 1.0), BAR))
	draw_rect(full, Look.INK if _flash > 0.0 else Look.ORANGE)
	if _notch < 0.99:
		draw_rect(Rect2(WIDE * _notch - 2.0, rail.position.y - 8.0, 4, BAR + 8.0), ink)


func _draw_chip(chip: Dictionary, box: Rect2) -> void:
	draw_rect(box, Color(Look.INK, PLATE))
	var tick := Rect2(box.position + Vector2(10, 9), Vector2(22, 22))
	TickRow.draw_box(self, tick, chip.mark, Look.ORANGE)
	var room := box.size.x - 52.0
	var high := 22
	var wide := Look.TEXT.get_string_size(chip.text, HORIZONTAL_ALIGNMENT_LEFT, -1, high).x
	if wide > room:
		high = floori(high * room / wide)
	draw_string(
		Look.TEXT,
		box.position + Vector2(42, 28),
		chip.text,
		HORIZONTAL_ALIGNMENT_LEFT,
		-1,
		high,
		Look.DUST if chip.mark == TickRow.Mark.MISSED else Look.BONE
	)
