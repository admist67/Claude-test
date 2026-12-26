class_name TickRow
extends HBoxContainer
## One line of an order: a box to tick, what it is about, and what it pays or how far it is.

enum Mark {
	OPEN,
	DONE,
	MISSED,
	PAID,  ## in an earlier attempt
}
const HIGH := 42.0
const BOX := 26.0


class Box:
	extends Control
	var mark := Mark.OPEN

	func _init(shown: Mark) -> void:
		mark = shown
		custom_minimum_size = Vector2(BOX, BOX)
		size_flags_vertical = SIZE_SHRINK_CENTER
		mouse_filter = MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var paid := mark == Mark.PAID
		TickRow.draw_box(
			self, Rect2(0, 0, BOX, BOX), mark, Color(Look.BONE, 0.45) if paid else Look.ORANGE
		)


## `strong` is the main thing among the lines, its sum is not a bonus.
func _init(what: String, sum: String, mark := Mark.OPEN, strong := false, high := HIGH) -> void:
	add_theme_constant_override("separation", 12)
	custom_minimum_size.y = high
	mouse_filter = MOUSE_FILTER_IGNORE
	add_child(Box.new(mark))
	var words := Look.label(what, &"Small")
	words.size_flags_horizontal = SIZE_EXPAND_FILL
	words.size_flags_vertical = SIZE_SHRINK_CENTER
	words.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var alive := mark == Mark.OPEN or mark == Mark.DONE
	Look.tint(words, Look.BONE if alive else Look.DUST)
	add_child(words)
	var number := Look.label(sum, &"Figure" if alive else &"Small")
	number.size_flags_vertical = SIZE_SHRINK_CENTER
	if alive:
		number.add_theme_font_size_override("font_size", 34)
		if not strong:
			Look.tint(number, Look.ORANGE)
	add_child(number)


## What only holds so far is not ticked before the goal is reached as well.
static func of(check: Check, goal: Check) -> Mark:
	if check.state == Check.State.LOST:
		return Mark.MISSED
	var earned := check.state == Check.State.MET
	if check.state == Check.State.HOLDS:
		earned = goal.state == Check.State.MET
	return Mark.DONE if earned else Mark.OPEN


static func draw_box(on: CanvasItem, box: Rect2, mark: Mark, color: Color) -> void:
	if mark == Mark.DONE or mark == Mark.PAID:
		on.draw_rect(box, color)
		on.draw_texture_rect(preload("res://ui/icons/check.svg"), box.grow(-3.0), false, Look.INK)
		return
	on.draw_rect(box.grow(-1.0), Look.DUST, false, 2.0)
	if mark == Mark.MISSED:
		var middle := box.get_center()
		var half := Vector2(box.size.x * 0.27, 0)
		on.draw_line(middle - half, middle + half, Look.DUST, 3.0)
