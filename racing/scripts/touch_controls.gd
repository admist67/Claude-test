class_name TouchControls extends Control
## Multi-touch buttons drawn in code: steer on the left, pedals and nitro on the right.
## Each finger is tracked by index; sliding between ◀ and ▶ works.

var nitro_level := 0.0
var nitro_on := false
var _buttons := []          # [{id, action, center, radius, label}]
var _touch := {}            # finger index -> button id
var _pressed := {}          # button id -> finger count
var _font: Font


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_font = load("res://assets/fonts/Nunito-900.ttf")
	get_viewport().size_changed.connect(_layout)
	_layout()


func _layout() -> void:
	# size from the viewport itself: a Control under a CanvasLayer can start at size 0
	var vs := get_viewport().get_visible_rect().size
	position = Vector2.ZERO
	size = vs
	var w := vs.x
	var h := vs.y
	_buttons = [
		{"id": "left", "action": "steer_left", "c": Vector2(125, h - 130), "r": 92.0, "label": "◀"},
		{"id": "right", "action": "steer_right", "c": Vector2(330, h - 130), "r": 92.0, "label": "▶"},
		{"id": "gas", "action": "gas", "c": Vector2(w - 130, h - 150), "r": 100.0, "label": "ГАЗ"},
		{"id": "brake", "action": "brake", "c": Vector2(w - 340, h - 105), "r": 78.0, "label": "ТОРМОЗ"},
		{"id": "nitro", "action": "nitro", "c": Vector2(w - 165, h - 370), "r": 72.0, "label": "НИТРО"},
	]
	queue_redraw()


func _hit(p: Vector2) -> String:
	var best := ""
	var best_d := INF
	for b in _buttons:
		var d: float = p.distance_to(b.c)
		if d < b.r * 1.3 and d < best_d:
			best_d = d
			best = b.id
	return best


func _input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var e := event as InputEventScreenTouch
		var p := _to_local(e.position)
		if e.pressed:
			var id := _hit(p)
			if id != "":
				_set_finger(e.index, id)
				get_viewport().set_input_as_handled()
		else:
			_set_finger(e.index, "")
	elif event is InputEventScreenDrag:
		var e := event as InputEventScreenDrag
		if _touch.has(e.index):
			var id := _hit(_to_local(e.position))
			var cur: String = _touch[e.index]
			# fingers slide only between the two steering buttons
			if id != cur and (cur in ["left", "right"]) and (id in ["left", "right"]):
				_set_finger(e.index, id)


func _to_local(p: Vector2) -> Vector2:
	return get_global_transform_with_canvas().affine_inverse() * p


func _set_finger(index: int, id: String) -> void:
	var old: String = _touch.get(index, "")
	if old == id:
		return
	if old != "":
		_pressed[old] = maxi(0, _pressed.get(old, 1) - 1)
		if _pressed[old] == 0:
			Input.action_release(_action(old))
		_touch.erase(index)
	if id != "":
		_touch[index] = id
		_pressed[id] = _pressed.get(id, 0) + 1
		Input.action_press(_action(id))
		if id == "brake" or id == "nitro":
			Input.vibrate_handheld(15)
	queue_redraw()


func release_all() -> void:
	for id in _pressed:
		if _pressed[id] > 0:
			Input.action_release(_action(id))
	_pressed.clear()
	_touch.clear()
	queue_redraw()


func _action(id: String) -> String:
	for b in _buttons:
		if b.id == id:
			return b.action
	return ""


func set_nitro(level: float, on: bool) -> void:
	if absf(level - nitro_level) > 0.01 or on != nitro_on:
		nitro_level = level
		nitro_on = on
		queue_redraw()


func _draw() -> void:
	for b in _buttons:
		var down: bool = _pressed.get(b.id, 0) > 0
		var c: Vector2 = b.c
		var r: float = b.r
		var base := Color(1, 1, 1, 0.16 if not down else 0.38)
		if b.id == "gas":
			base = Color(0.3, 0.9, 0.4, 0.28 if not down else 0.55)
		elif b.id == "brake":
			base = Color(1.0, 0.35, 0.3, 0.25 if not down else 0.55)
		elif b.id == "nitro":
			var ready := nitro_level > 0.05
			base = Color(0.25, 0.65, 1.0, (0.18 if not ready else 0.35) + (0.3 if down else 0.0))
		draw_circle(c, r, base)
		draw_arc(c, r, 0, TAU, 48, Color(1, 1, 1, 0.55), 3.0, true)
		if b.id == "nitro":
			draw_arc(c, r - 8, -PI * 0.5, -PI * 0.5 + TAU * nitro_level, 48, Color(0.5, 0.85, 1.0, 0.95), 10.0, true)
		var fs := 46 if b.label.length() == 1 else 22
		var ts := _font.get_string_size(b.label, HORIZONTAL_ALIGNMENT_CENTER, -1, fs)
		draw_string_outline(_font, c + Vector2(-ts.x * 0.5, ts.y * 0.32), b.label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 6, Color(0, 0, 0, 0.5))
		draw_string(_font, c + Vector2(-ts.x * 0.5, ts.y * 0.32), b.label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1, 1, 1, 0.95))
