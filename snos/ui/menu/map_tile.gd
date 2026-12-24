class_name MapTile
extends Control
## One map in the row: its picture on a plate, its name and what kind of place it is.

const BAND := 104.0

var card: MapCard
var number := 1
## 0 for one in the row, 1 for the chosen one, anything between while they change places.
var chosen := 0.0:
	set(value):
		chosen = value
		queue_redraw()


func _init(what: MapCard, place: int) -> void:
	card = what
	number = place
	name = String(card.id).to_pascal_case()
	focus_mode = FOCUS_ALL
	# The row looks after the thumb: the same touch may choose a card or push them all.
	mouse_filter = MOUSE_FILTER_IGNORE
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)
	resized.connect(queue_redraw)


func _draw() -> void:
	var box := Rect2(Vector2.ZERO, size)
	var light := Color.WHITE.lerp(Color(0.5, 0.48, 0.46), 1.0 - chosen)
	light.a = 1.0
	var cut := Look.CUT * 1.5
	if card.picture:
		Plates.picture(self, box, cut, card.picture, light)
	else:
		Plates.plan(self, box, cut, hash(card.id), light)
	var band := Rect2(0, size.y - BAND, size.x, BAND)
	Plates.fill(self, band, cut, Color(Look.INK, 0.86))
	var words := Look.BONE.lerp(Look.DUST, 1.0 - chosen)
	_write(Look.HEAD, Vector2(26, band.position.y + 56), card.title.to_upper(), 54, words)
	_write(Look.TEXT, Vector2(26, band.position.y + 88), card.place, 25, Look.DUST)
	_tag()
	if has_focus(true):
		Plates.line(self, box.grow(10.0), cut + 6.0, Look.BONE, 4.0)
	if chosen > 0.01:
		Plates.line(self, box, cut, Color(Look.ORANGE, chosen), 5.0)
	else:
		Plates.line(self, box, cut, Look.HAIRLINE, 2.0)


func _tag() -> void:
	var box := Rect2(0, 0, 66, 44)
	draw_rect(box, Look.ORANGE.lerp(Look.INK, 1.0 - chosen))
	var color := Look.INK.lerp(Look.DUST, 1.0 - chosen)
	draw_string(
		Look.NOTE, Vector2(0, 31), "%02d" % number, HORIZONTAL_ALIGNMENT_CENTER, 66, 24, color
	)


func _write(font: Font, at: Vector2, text: String, height: int, color: Color) -> void:
	var room := size.x - at.x - Look.CUT * 1.5
	var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, height).x
	# A long name gets smaller instead of losing its end.
	var fitting := height if wide <= room else maxi(int(height * room / wide), 20)
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, room, fitting, color)
