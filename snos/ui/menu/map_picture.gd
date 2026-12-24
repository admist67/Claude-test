class_name MapPicture
extends Control
## The picture of a map across the whole screen, or a plan of the place if there is none yet.

var card: MapCard
var zoom := 1.0:
	set(value):
		zoom = value
		queue_redraw()


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	clip_contents = true


func _draw() -> void:
	var box := Rect2(Vector2.ZERO, size)
	box = Rect2(size * 0.5 - size * zoom * 0.5, size * zoom)
	if card and card.picture:
		Plates.picture(self, box, 0.0, card.picture)
	else:
		Plates.plan(self, box, 0.0, hash(card.id) if card else 1)
