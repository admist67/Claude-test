class_name BaseSign
extends Button
## A sign tied to a thing in the yard: what it is and how things stand there, with a line down to
## the thing itself.

const PAD := 18.0
const HIGH := 84.0
const DOT := 7.0
const PIP := Vector2(38, 8)

## Where the thing is on the screen, in the space of the page.
var spot := Vector2.INF:
	set(value):
		if not spot.is_equal_approx(value):
			spot = value
			queue_redraw()
## So many of so many, drawn as a row of notches; nothing without them.
var pips := Vector2i.ZERO:
	set(value):
		pips = value
		_measure()
## Something can be done there right now.
var calls := false

var _title: String
var _line := ""


func _init(title: String) -> void:
	_title = title.to_upper()
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())
	Feel.wire(self)


func tell(line: String, call_out := false) -> void:
	_line = line
	calls = call_out
	_measure()


func _measure() -> void:
	var wide := maxf(
		Look.HEAD.get_string_size(_title, HORIZONTAL_ALIGNMENT_LEFT, -1, 34).x,
		Look.TEXT.get_string_size(_line, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	)
	wide = maxf(wide, pips.y * (PIP.x + 6.0) - 6.0)
	custom_minimum_size = Vector2(wide + 2.0 * PAD, HIGH + (18.0 if pips.y else 0.0))
	size = custom_minimum_size
	queue_redraw()


func _draw() -> void:
	var box := Rect2(Vector2.ZERO, size)
	if spot.is_finite():
		var to := spot - position
		var from := Vector2(clampf(to.x, 18.0, size.x - 30.0), size.y if to.y > size.y else 0.0)
		draw_line(from, to, Color(Look.BONE, 0.75), 2.0, true)
		draw_circle(to, DOT + 3.0, Look.BONE)
		draw_circle(to, DOT, Look.ORANGE)
	var down := button_pressed or is_pressed()
	Plates.fill(self, box, Look.CUT, Look.SOOT if down else Look.PLATE)
	Plates.line(self, box, Look.CUT, Look.ORANGE if calls else Look.HAIRLINE, 2.0)
	draw_string(Look.HEAD, Vector2(PAD, 42), _title, HORIZONTAL_ALIGNMENT_LEFT, -1, 34, Look.BONE)
	var color := Look.ORANGE if calls else Look.DUST
	draw_string(Look.TEXT, Vector2(PAD, 70), _line, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, color)
	for i in pips.y:
		var notch := Rect2(Vector2(PAD + i * (PIP.x + 6.0), 82), PIP)
		draw_rect(notch, Look.ORANGE if i < pips.x else Color(Look.BONE, 0.2))
	if has_focus(true):
		Plates.line(self, box.grow(7.0), Look.CUT + 5.0, Look.BONE, 4.0)
