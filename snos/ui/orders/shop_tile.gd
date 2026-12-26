class_name ShopTile
extends Button
## One tool in the shop: owned, within reach of the purse, or still too dear.

const BAND := 52.0
const TOP := 34.0
const AIR := 1.14
const FLAG := Vector2(62, 44)
const PIP := Vector2(30, 10)

var card: Dictionary
## The one that is being told about beside the tiles.
var told := false

var _glow := 0.0:
	set(value):
		_glow = value
		queue_redraw()
var _picture: Texture2D
var _tick: Texture2D = preload("res://ui/icons/check.svg")


func _init(what: Dictionary) -> void:
	card = what
	name = String(card.id).to_pascal_case()
	size_flags_horizontal = SIZE_EXPAND_FILL
	size_flags_vertical = SIZE_EXPAND_FILL
	_picture = ToolCards.picture(card)
	if _picture == null:
		_picture = ToolCards.icon(card)
	for state: String in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		add_theme_stylebox_override(state, StyleBoxEmpty.new())


## It is ours now.
func flash() -> void:
	_glow = 1.0
	Look.motion(self).tween_property(self, "_glow", 0.0, 0.8)


func _draw() -> void:
	var box := Rect2(Vector2.ZERO, size)
	var own := Career.owns(card.id)
	var near := own or Career.can_buy(card.id)
	var fill := Look.SOOT if own else Look.INK
	Plates.fill(self, box, Look.CUT, fill.lerp(Look.ORANGE, _glow))
	var light := Color.WHITE if own else Color(0.92, 0.92, 0.92)
	if not near:
		light = Color(0.55, 0.55, 0.55, 0.7)
	var room := Vector2(size.x - 16.0, size.y - BAND - TOP + 4.0)
	var share := room / _picture.get_size()
	var shown := _picture.get_size() * minf(share.x * AIR, share.y)
	var at := Vector2(8, TOP) + (room - shown) * 0.5
	draw_texture_rect(_picture, Rect2(at, shown), false, light)
	_write_name(Look.BONE if near else Look.DUST)
	if own:
		draw_texture_rect(_tick, Rect2(size.x - 44, 10, 32, 32), false, Look.BONE)
		_draw_mods()
	else:
		_write_price(near)
	if told:
		Plates.line(self, box, Look.CUT, Look.ORANGE, 4.0)
	else:
		Plates.line(self, box, Look.CUT, Look.HAIRLINE, 2.0)
	if has_focus(true):
		Plates.line(self, box.grow(8.0), Look.CUT + 5.0, Look.BONE, 4.0)


func _write_name(color: Color) -> void:
	var text_of: String = (card.title as String).to_upper()
	var room := size.x - 32.0
	var high := 32
	var wide := Look.HEAD.get_string_size(text_of, HORIZONTAL_ALIGNMENT_LEFT, -1, high).x
	if wide > room:
		high = floori(high * room / wide)
	var at := Vector2(16, size.y - 17)
	draw_string(Look.HEAD, at, text_of, HORIZONTAL_ALIGNMENT_LEFT, -1, high, color)


## A notch for each modification, bright when it is there.
func _draw_mods() -> void:
	var mods := Mods.of_tool(card.id)
	for i in mods.size():
		var color := Look.ORANGE if Career.owns(mods[i].id) else Color(Look.BONE, 0.2)
		draw_rect(Rect2(16.0 + i * (PIP.x + 6.0), 20.0, PIP.x, PIP.y), color)


## The price at the right, and the number of the order it is needed for at the left.
func _write_price(near: bool) -> void:
	var price := Money.text(Career.PRICES[card.id])
	var color := Look.BONE if near else Look.DUST
	var room := size.x - 14.0
	draw_string(Look.HEAD, Vector2(0, 38), price, HORIZONTAL_ALIGNMENT_RIGHT, room, 32, color)
	if card.id != Advice.wanted():
		return
	var helps := Advice.helps_in(card.id)
	if helps == null:
		return
	draw_rect(Rect2(Vector2.ZERO, FLAG), Look.ORANGE)
	var number := "№ %d" % helps.number
	draw_string(
		Look.NOTE, Vector2(0, 31), number, HORIZONTAL_ALIGNMENT_CENTER, FLAG.x, 22, Look.INK
	)
