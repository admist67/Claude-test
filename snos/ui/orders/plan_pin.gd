class_name PlanPin
extends Button
## The number of an order on the plan: chosen, open, still locked or done, with its bonuses.

## The plate is smaller than what a thumb may touch.
const TOUCH := 92.0
const PLATE := 64.0
const CUT := 14.0
const LETTERS := 46

var order: Order
var chosen := false:
	set(value):
		if chosen != value:
			chosen = value
			queue_redraw()

var _tick: Texture2D = preload("res://ui/icons/check.svg")


func _init(what: Order) -> void:
	order = what
	name = String(order.id).to_pascal_case()
	size = Vector2.ONE * TOUCH
	pivot_offset = size * 0.5
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())


func _draw() -> void:
	var open := Career.is_open(order)
	var done := Career.is_done(order)
	var middle := size * 0.5
	var half := PLATE * 0.5 * (1.15 if chosen else 1.0)
	var box := Rect2(middle - Vector2.ONE * half, Vector2.ONE * half * 2.0)
	var fill := Look.ORANGE
	var ink := Look.INK
	if not chosen:
		fill = Look.SOOT if done else Color(Look.INK, 0.92 if open else 0.7)
		ink = Look.BONE if open else Color(Look.DUST, 0.6)
	Plates.fill(self, box, CUT, fill)
	if not chosen:
		var waits := open and not done
		Plates.line(self, box, CUT, Look.ORANGE if waits else Look.HAIRLINE, 3.0 if waits else 2.0)
	if done:
		_draw_done(middle, ink)
	else:
		var at := middle + Vector2(-half, LETTERS * 0.35)
		draw_string(
			Look.HEAD, at, str(order.number), HORIZONTAL_ALIGNMENT_CENTER, half * 2.0, LETTERS, ink
		)
	if has_focus(true):
		Plates.line(self, box.grow(7.0), CUT + 4.0, Look.BONE, 4.0)


## A tick, and a notch for every bonus.
func _draw_done(middle: Vector2, ink: Color) -> void:
	draw_texture_rect(_tick, Rect2(middle + Vector2(-17, -25), Vector2(34, 34)), false, ink)
	var count := order.bonuses.size()
	for i in count:
		var color := Color(ink, 0.28)
		if Career.has_bonus(order, i):
			color = Look.INK if chosen else Look.ORANGE
		var at := middle + Vector2((i - count * 0.5) * 21.0 + 2.0, 15.0)
		draw_rect(Rect2(at, Vector2(17, 7)), color)
