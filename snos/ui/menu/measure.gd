class_name Measure
extends Control
## A row of notches: how much of something a tool has.

const NOTCH := Vector2(40, 14)
const GAP := 6.0

var level := 0:
	set(value):
		level = value
		queue_redraw()


func _init() -> void:
	custom_minimum_size = Vector2(ToolCards.MOST * (NOTCH.x + GAP) - GAP, NOTCH.y)
	size_flags_vertical = SIZE_SHRINK_CENTER
	mouse_filter = MOUSE_FILTER_IGNORE


func _draw() -> void:
	for i in ToolCards.MOST:
		var color := Look.ORANGE if i < level else Color(Look.BONE, 0.16)
		draw_rect(Rect2(Vector2(i * (NOTCH.x + GAP), 0), NOTCH), color)
