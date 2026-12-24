class_name ToolTile
extends Button
## One tool in the gallery. Pressed in means that it goes along.

const BAND := 52.0
const BOX := 34.0
const AIR := 1.14
## The corner with the tick answers to a finger, not to a needle.
const CORNER := 96.0

var card: Dictionary
## The one that is being told about beside the tiles.
var told := false:
	set(value):
		told = value
		queue_redraw()

## The last touch went to the tick and not to the picture.
var tick_touched := false

var _picture: Texture2D
var _tick: Texture2D = preload("res://ui/icons/check.svg")


func _init(what: Dictionary) -> void:
	card = what
	name = String(card.id).to_pascal_case()
	toggle_mode = true
	size_flags_horizontal = SIZE_EXPAND_FILL
	size_flags_vertical = SIZE_EXPAND_FILL
	_picture = ToolCards.picture(card)
	if _picture == null:
		_picture = ToolCards.icon(card)
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())


func _gui_input(event: InputEvent) -> void:
	var click := event as InputEventMouseButton
	if click and click.pressed:
		tick_touched = Rect2(size.x - CORNER, 0, CORNER, CORNER).has_point(click.position)


func _draw() -> void:
	var box := Rect2(Vector2.ZERO, size)
	var held := is_pressed() != button_pressed
	Plates.fill(self, box, Look.CUT, Look.SOOT if button_pressed or held else Look.INK)
	var light := Color.WHITE if button_pressed else Color(0.55, 0.55, 0.55, 0.7)
	var room := Vector2(size.x - 16.0, size.y - BAND - 6.0)
	var share := room / _picture.get_size()
	# The renders have air around them, so they may be a little wider than the plate.
	var shown := _picture.get_size() * minf(share.x * AIR, share.y)
	var at := Vector2(8, 6) + (room - shown) * 0.5
	draw_texture_rect(_picture, Rect2(at, shown), false, light)
	_write_name()
	_draw_box()
	if told:
		Plates.line(self, box, Look.CUT, Look.ORANGE, 4.0)
	else:
		Plates.line(self, box, Look.CUT, Look.HAIRLINE, 2.0)
	if has_focus(true):
		Plates.line(self, box.grow(8.0), Look.CUT + 5.0, Look.BONE, 4.0)


func _write_name() -> void:
	var text: String = (card.title as String).to_upper()
	var room := size.x - 32.0
	var height := 32
	var wide := Look.HEAD.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, height).x
	if wide > room:
		height = int(height * room / wide)
	var color := Look.BONE if button_pressed else Look.DUST
	draw_string(
		Look.HEAD, Vector2(16, size.y - 17), text, HORIZONTAL_ALIGNMENT_LEFT, -1, height, color
	)


## Ticked off like a line on a list.
func _draw_box() -> void:
	var box := Rect2(size.x - BOX - 12.0, 12.0, BOX, BOX)
	if button_pressed:
		draw_rect(box, Look.ORANGE)
		draw_texture_rect(_tick, box.grow(-5.0), false, Look.INK)
	else:
		draw_rect(box, Look.DUST, false, 2.0)
