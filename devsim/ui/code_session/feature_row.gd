extends Panel
## One feature of the order: name, progress X/Y with a preview ghost, "?" and bug badges.
## Tappable when the selected card can target it.

signal tapped

const K := preload("res://ui/ui_kit.gd")
const CardView := preload("res://ui/code_session/card_view.gd")
const SIZE := Vector2(352, 112)
const BAR := Rect2(16, 50, 320, 16)

var color := K.TEXT
var _count: Label
var _fill: Panel
var _ghost: Panel
var _gain: Label
var _suspect: Panel
var _bugs: Panel
var _bugs_l: Label
var _done: Panel
var _progress := 0
var _need := 1
var _target := 0  # 0 off, 1 can target, 2 chosen
var _t := 0.0


func setup(f: Dictionary) -> void:
	color = CardView.type_color(f["type"])
	size = SIZE
	pivot_offset = SIZE * 0.5
	mouse_filter = Control.MOUSE_FILTER_STOP
	gui_input.connect(_on_input)
	K.dot(self, Vector2(26, 25), 8, color)
	K.lbl(self, f["name"], Vector2(42, 7), 25, K.TEXT, K.nun9)
	_count = K.lbl(self, "", Vector2(200, 10), 22, K.DIM, K.mono, 136, HORIZONTAL_ALIGNMENT_RIGHT)
	K.pnl(self, BAR.position, BAR.size, K.sb(Color(1, 1, 1, 0.1), 8))
	_ghost = K.pnl(self, BAR.position, Vector2(0, BAR.size.y), K.sb(Color(color, 0.4), 8))
	_fill = K.pnl(self, BAR.position, Vector2(0, BAR.size.y), K.sb(color, 8))
	_gain = K.lbl(self, "", Vector2(236, 74), 20, color, K.nun9, 100, HORIZONTAL_ALIGNMENT_RIGHT)
	_suspect = _pill(Vector2(16, 76), 34, Color(K.BUG, 0.18), K.BUG, "?")
	_bugs = _pill(Vector2(58, 76), 96, Color(K.BUG, 0.3), K.BUG, "")
	_bugs_l = _bugs.get_child(0)
	_done = _pill(Vector2(16, 76), 104, Color(K.MINT, 0.18), K.MINT, "готово ✓")
	set_state(f, false)
	set_target(0)


func set_state(f: Dictionary, animate := true) -> void:
	_need = f["need"]
	var p: int = f["progress"]
	if animate and p != _progress:
		animate_progress(_progress, p, 0.3)
	else:
		_progress = p
		_fill.size.x = _bar_w(p)
	_count.text = "%d/%d" % [mini(p, _need), _need]
	_suspect.visible = f["suspect"]
	_bugs.visible = f["known"] > 0
	_bugs_l.text = "баг ×%d" % f["known"]
	var done: bool = p >= _need
	_done.visible = done and not f["suspect"] and f["known"] == 0
	_bugs.position.x = 58.0 if f["suspect"] else 16.0
	if _done.visible:
		_bugs.position.x = 16.0


func animate_progress(from: int, to: int, dur: float) -> void:
	_progress = to
	_fill.size.x = _bar_w(from)
	var tw := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(_fill, "size:x", _bar_w(to), dur)
	_count.text = "%d/%d" % [mini(to, _need), _need]


func preview(add: int) -> void:
	_ghost.size.x = _bar_w(_progress + add) if add > 0 else 0.0
	_gain.text = "+%d" % add if add > 0 else ""


func set_target(mode: int) -> void:
	_target = mode
	var st: StyleBoxFlat
	match mode:
		1:
			st = K.sb(Color(K.MINT, 0.06), 14, Color(K.MINT, 0.5), 2)
		2:
			st = K.sb(Color(K.MINT, 0.12), 14, K.MINT, 3)
		_:
			st = K.sb(Color(1, 1, 1, 0.03), 14)
	add_theme_stylebox_override("panel", st)
	if mode == 0:
		preview(0)


func punch(s := 1.12) -> void:
	scale = Vector2(s, s)
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(
		self, "scale", Vector2.ONE, 0.22
	)


func pop(which: String) -> void:
	var n: Control = {"suspect": _suspect, "bugs": _bugs, "done": _done}[which]
	n.pivot_offset = n.size * 0.5
	n.scale = Vector2(1.6, 1.6)
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(
		n, "scale", Vector2.ONE, 0.25
	)


func bar_end() -> Vector2:
	return position + BAR.position + Vector2(_fill.size.x, 0)


func _process(delta: float) -> void:
	if _target == 1:
		_t += delta
		self_modulate = Color(1, 1, 1, 0.75 + 0.25 * sin(_t * 6.0))
	elif self_modulate.a < 1.0:
		self_modulate = Color.WHITE


func _bar_w(p: int) -> float:
	return BAR.size.x * clampf(float(p) / float(maxi(1, _need)), 0.0, 1.0)


func _pill(pos: Vector2, w: float, bg: Color, fg: Color, t: String) -> Panel:
	var p := K.pnl(self, pos, Vector2(w, 28), K.sb(bg, 14, fg, 2))
	K.lbl(p, t, Vector2(0, 1), 17, fg, K.nun9, w, HORIZONTAL_ALIGNMENT_CENTER)
	return p


func _on_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		tapped.emit()
