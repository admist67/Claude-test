extends Panel
## One snippet card in the hand: type stripe, focus cost, name, effect, warning. A card kept
## from last hour wears a "заготовка" tag and shows its cheaper cost.

signal tapped

const K := preload("res://ui/ui_kit.gd")
const SIZE := Vector2(234, 190)

var id := ""
var color := K.TEXT
var _reason: Label
var _dots: Control
var _stripe: Panel
var _tag: Panel
var _blocked := false
var _selected := false


static func type_color(t: String) -> Color:
	var by_type := {
		"ui": K.T_UI,
		"logic": K.T_LOGIC,
		"data": K.T_DATA,
		"net": K.T_NET,
		"qa": K.T_QA,
		"self": K.WARM,
		"junk": K.BUG,
	}
	return by_type.get(t, K.COLD)


func setup(card_id: String, def: Dictionary, effect: String, w: float) -> void:
	id = card_id
	color = type_color(def["type"])
	size = Vector2(w, SIZE.y)
	pivot_offset = size * 0.5
	mouse_filter = Control.MOUSE_FILTER_STOP
	gui_input.connect(_on_input)
	_stripe = K.pnl(self, Vector2(16, 14), Vector2(44, 6), K.sb(color, 3))
	_dots = Control.new()
	_dots.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dots)
	set_cost(int(def["cost"]))
	var narrow := w < 210.0
	var tw := w - 28
	var name_l := _text(def["name"], Vector2(14, 28), 21 if narrow else 23, K.TEXT, K.nun9, tw)
	var y := 28.0 + name_l.get_line_count() * (27.0 if narrow else 29.0) + 4.0
	var eff := _text(effect, Vector2(14, y), 18 if narrow else 19, color.lightened(0.1), K.nun, tw)
	y += eff.get_line_count() * (23.0 if narrow else 24.0) + 2.0
	if def.has("warn"):
		_text(def["warn"], Vector2(14, y), 14 if narrow else 15, K.BUG, K.nun, tw)
	elif def.has("note"):
		_text(def["note"], Vector2(14, y), 14 if narrow else 15, K.DIM, K.nun, tw)
	_reason = _text("", Vector2(0, SIZE.y - 28), 15, K.TEXT, K.nun9, w)
	_reason.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style()


## Focus pips in the top right corner (junk with a negative cost shows none).
func set_cost(c: int) -> void:
	for d in _dots.get_children():
		d.free()
	if c < 0:
		return
	for k in 2:
		var on := k < c
		K.dot(
			_dots,
			Vector2(size.x - 26 - k * 24, 18),
			8,
			K.COLD if on else Color(0, 0, 0, 0),
			K.COLD if on else Color(1, 1, 1, 0.28),
			0 if on else 2
		)


## Kept from last hour: costs one focus less, says so with a mint tag over the stripe.
func set_prepared(c: int) -> void:
	set_cost(c)
	if _tag:
		return
	_stripe.visible = false
	_tag = K.pnl(self, Vector2(10, 8), Vector2(112, 22), K.sb(K.MINT, 11))
	K.lbl(
		_tag,
		"заготовка −1",
		Vector2(0, 1),
		14,
		Color("10231c"),
		K.nun9,
		112,
		HORIZONTAL_ALIGNMENT_CENTER
	)
	_tag.scale = Vector2(0.4, 0.4)
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(
		_tag, "scale", Vector2.ONE, 0.25
	)


func set_selected(on: bool) -> void:
	_selected = on
	_style()


func set_blocked(reason: String) -> void:
	_blocked = reason != ""
	_reason.text = reason
	modulate = Color(1, 1, 1, 0.5) if _blocked else Color.WHITE
	_style()


func is_blocked() -> bool:
	return _blocked


func _style() -> void:
	var st := K.sb(K.CARD, 16, K.MINT if _selected else K.LINE, 3 if _selected else 2)
	if _selected:
		st.shadow_color = Color(K.MINT, 0.35)
		st.shadow_size = 16
	add_theme_stylebox_override("panel", st)


## Wrapped text: autowrap and width are set before the label enters the tree, otherwise the
## unwrapped width sticks as its minimum size.
func _text(t: String, pos: Vector2, fs: int, c: Color, f: Font, w: float) -> Label:
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(w, 0)
	l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", fs)
	l.add_theme_color_override("font_color", c)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.text = t
	add_child(l)
	l.position = pos
	l.size = Vector2(w, 0)
	return l


func _on_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		tapped.emit()
