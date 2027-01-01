class_name GoalCard
extends Button
## What the brigade works for in the long run: the excavator, part by part, and what brings the next
## one. A line ties it to the machine in the yard.

const SIZE := Vector2(470, 132)
const PAD := 20.0
const PIP := Vector2(44, 9)

## Where the machine is on the screen, in the space of this card.
var spot := Vector2.INF:
	set(value):
		if not spot.is_equal_approx(value):
			spot = value
			queue_redraw()

var _title := ""
var _line := ""
var _calls := false


func _init() -> void:
	name = "Excavator"
	custom_minimum_size = SIZE
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	Feel.wire(self)


## How things stand with it now; `fresh` when a part is there that nobody has looked at yet.
func tell(fresh: bool) -> void:
	_calls = fresh
	var part := Digger.next_part()
	_title = "Собираем экскаватор"
	if part.is_empty():
		_title = "Экскаватор собран"
		_line = "Ждёт у начала каждого наряда"
	elif fresh:
		_line = "Новая часть на месте!"
	else:
		var order := Career.find(part.order)
		_line = "Дальше %s, за наряд № %d" % [(part.title as String).to_lower(), order.number]
	queue_redraw()


func _draw() -> void:
	var box := Rect2(Vector2.ZERO, size)
	if spot.is_finite() and spot.y < -20.0:
		var from := Vector2(clampf(spot.x, 24.0, size.x - 30.0), 0.0)
		draw_line(from, spot, Color(Look.BONE, 0.75), 2.0, true)
		draw_circle(spot, BaseSign.DOT + 3.0, Look.BONE)
		draw_circle(spot, BaseSign.DOT, Look.ORANGE)
	Plates.fill(self, box, Look.CUT, Look.SOOT if is_pressed() else Look.PLATE)
	Plates.line(self, box, Look.CUT, Look.ORANGE if _calls else Look.HAIRLINE, 2.0)
	_write(Look.HEAD, 50.0, _title.to_upper(), 40, Look.BONE)
	for i in Digger.PARTS.size():
		var notch := Rect2(Vector2(PAD + i * (PIP.x + 7.0), 65), PIP)
		draw_rect(notch, Look.ORANGE if i < Digger.count() else Color(Look.BONE, 0.22))
	_write(Look.TEXT, 106.0, _line, 24, Look.ORANGE if _calls else Look.DUST)
	if has_focus(true):
		Plates.line(self, box.grow(7.0), Look.CUT + 5.0, Look.BONE, 4.0)


func _write(font: Font, down: float, words: String, high: int, color: Color) -> void:
	var room := size.x - 2.0 * PAD
	draw_string(font, Vector2(PAD, down), words, HORIZONTAL_ALIGNMENT_LEFT, room, high, color)
