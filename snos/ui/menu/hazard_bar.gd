class_name HazardBar
extends Control
## Progress as barrier tape that is being unrolled.

const HEIGHT := 16.0
const STEP := 28.0

var part := 0.0:
	set(value):
		if not is_equal_approx(part, value):
			part = value
			queue_redraw()


func _init() -> void:
	custom_minimum_size.y = HEIGHT
	size.y = HEIGHT
	mouse_filter = MOUSE_FILTER_IGNORE


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(Look.BONE, 0.16))
	var done := Rect2(0, 0, size.x * clampf(part, 0.0, 1.0), size.y)
	draw_rect(done, Look.ORANGE)
	Plates.hatch(self, done, STEP, 8.0, Look.INK)
