class_name DestroyedMeter
extends Control
## How much of the map is gone: a number and a thin line that fills up.

const BAR := 6.0
const PLATE := 0.74

## From 0 to 1.
var share := 0.0:
	set(value):
		if share != value:
			share = value
			queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(Look.INK, PLATE))
	var line := size.y - BAR
	draw_string(
		Look.NOTE, Vector2(16, line - 16), "РАЗРУШЕНО", HORIZONTAL_ALIGNMENT_LEFT, -1, 20, Look.DUST
	)
	var number := "%d%%" % roundi(share * 100.0)
	draw_string(
		Look.HEAD,
		Vector2(0, line - 10),
		number,
		HORIZONTAL_ALIGNMENT_RIGHT,
		size.x - 14.0,
		46,
		Look.BONE
	)
	draw_rect(Rect2(0, line, size.x, BAR), Color(Look.BONE, 0.2))
	draw_rect(Rect2(0, line, size.x * share, BAR), Look.ORANGE)
