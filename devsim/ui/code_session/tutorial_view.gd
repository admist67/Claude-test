extends Control
## The guided first order: the mentor explains each part of the screen in turn, a spotlight shows
## where to look, a pulsing finger shows where to tap, and only that spot takes taps. Steps come
## from content/tutorial.json; the session screen reports what the player did through signals.

signal finished(skipped: bool)

const K := preload("res://ui/ui_kit.gd")
const SPOT := preload("res://view/shaders/spotlight.gdshader")
const BW := 600.0  # bubble width
const EDGE_R := 80.0  # right margin: keeps the bubble clear of the ⚙ button
const INK := Color("2a1d22")

var ui: Control  # the session screen: rect_of() and the player's actions as signals
var _steps: Array = []
var _guide := "Палыч"
var _i := -1
var _step: Dictionary = {}
var _mat: ShaderMaterial
var _dim: ColorRect
var _hole := Rect2()
var _hole_tw: Tween
var _block: Array[Control] = []
var _cover: Control
var _ring: Panel
var _finger: Control
var _bubble: Panel
var _text: Label
var _type_tw: Tween
var _waiting_idle := false
var _skip_armed := false


func start(screen: Control, script: Dictionary, frame_size: Vector2) -> void:
	ui = screen
	size = frame_size
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_steps = script["steps"]
	_guide = script.get("guide", _guide)
	_dim = ColorRect.new()
	_dim.size = frame_size
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat = ShaderMaterial.new()
	_mat.shader = SPOT
	_mat.set_shader_parameter("rect_size", frame_size)
	_dim.material = _mat
	add_child(_dim)
	_dim.modulate.a = 0.0
	create_tween().tween_property(_dim, "modulate:a", 1.0, 0.4)
	for k in 4:
		_block.append(_blocker())
	_cover = _blocker()
	_ring = K.pnl(self, Vector2.ZERO, Vector2.ZERO, K.sb(Color(0, 0, 0, 0), 22, K.MINT, 3))
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pulse := _ring.create_tween().set_loops()
	pulse.tween_property(_ring, "modulate:a", 0.35, 0.55).set_trans(Tween.TRANS_SINE)
	pulse.tween_property(_ring, "modulate:a", 1.0, 0.55).set_trans(Tween.TRANS_SINE)
	_finger = _make_finger()
	add_child(_finger)
	_set_hole(Rect2())
	ui.offer_accepted.connect(_on_action.bind("accept"))
	ui.card_selected.connect(func(id: String) -> void: _on_selected(id))
	ui.card_played.connect(func(id: String, fid: String) -> void: _on_played(id, fid))
	ui.hour_ended.connect(func(kept: bool) -> void: _on_action("keep" if kept else "build"))
	ui.submitted.connect(_on_action.bind("submit"))
	ui.idle.connect(_on_idle)
	_next.call_deferred()


# ------------------------------------------------------------------ flow
func _next() -> void:
	_i += 1
	if _i >= _steps.size():
		_finish(false)
		return
	_step = _steps[_i]
	_hide_bubble()
	var d := float(_step.get("delay", 0.0))
	if d > 0.0:
		await get_tree().create_timer(d, false).timeout
	if not is_inside_tree():
		return
	if _step["wait"] == "tips":
		_show_tips()
		return
	var target: String = _step.get("target", "")
	var r: Rect2 = ui.rect_of(target) if target != "" else Rect2()
	if r.has_area():
		r = r.grow(float(_step.get("pad", 8.0)))
	_move_hole(r)
	var act: bool = _step["wait"] != "next"
	_cover.visible = not act
	_finger.visible = act and r.has_area()
	if _finger.visible:  # off-center, so the dot doesn't hide the label it points at
		_finger.position = r.get_center() + r.size * Vector2(0.2, 0.24)
	_show_bubble(r)


func _on_selected(id: String) -> void:
	if _step.get("wait", "") == "select:" + id and not _waiting_idle:
		_hide_bubble()
		get_tree().create_timer(0.18, false).timeout.connect(_next)


func _on_played(id: String, fid: String) -> void:
	var w: String = _step.get("wait", "")
	if w == "play:" + id or w == "play:%s:%s" % [id, fid]:
		_wait_idle()


func _on_action(what: String) -> void:
	if _step.get("wait", "") == what:
		_wait_idle()


func _wait_idle() -> void:
	_waiting_idle = true
	_finger.visible = false
	_hide_bubble()
	_move_hole(Rect2())
	_cover.visible = true


func _on_idle() -> void:
	if _waiting_idle:
		_waiting_idle = false
		_next()


func _finish(skipped: bool) -> void:
	_hide_bubble()
	var tw := create_tween().set_parallel()
	tw.tween_property(self, "modulate:a", 0.0, 0.3)
	tw.chain().tween_callback(finished.emit.bind(skipped))
	tw.chain().tween_callback(queue_free)


# ------------------------------------------------------------------ spotlight
func _blocker() -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(c)
	return c


func _move_hole(to: Rect2) -> void:
	if _hole_tw:
		_hole_tw.kill()
	var from := _hole
	if not from.has_area():
		from = Rect2(to.get_center(), Vector2.ZERO) if to.has_area() else from
	if not to.has_area():
		_set_hole(Rect2())
		return
	_hole_tw = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_hole_tw.tween_method(
		func(k: float) -> void:
			_set_hole(Rect2(from.position.lerp(to.position, k), from.size.lerp(to.size, k))),
		0.0,
		1.0,
		0.35
	)


func _set_hole(r: Rect2) -> void:
	_hole = r
	_mat.set_shader_parameter("hole", Vector4(r.position.x, r.position.y, r.size.x, r.size.y))
	_ring.visible = r.has_area()
	_ring.position = r.position - Vector2(6, 6)
	_ring.size = r.size + Vector2(12, 12)
	var w := size.x
	var h := size.y
	if not r.has_area():
		_place(_block[0], Rect2(Vector2.ZERO, size))
		for k in range(1, 4):
			_place(_block[k], Rect2())
		_place(_cover, Rect2())
		return
	_place(_block[0], Rect2(0, 0, w, r.position.y))
	_place(_block[1], Rect2(0, r.end.y, w, h - r.end.y))
	_place(_block[2], Rect2(0, r.position.y, r.position.x, r.size.y))
	_place(_block[3], Rect2(r.end.x, r.position.y, w - r.end.x, r.size.y))
	_place(_cover, r)


func _place(c: Control, r: Rect2) -> void:
	c.position = r.position
	c.size = r.size


## A tap hint: a dot that presses down and sends out a ring each time.
func _make_finger() -> Control:
	var f := Control.new()
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ripple := K.pnl(
		f, Vector2(-30, -30), Vector2(60, 60), K.sb(Color(0, 0, 0, 0), 30, K.MINT, 3)
	)
	ripple.pivot_offset = Vector2(30, 30)
	ripple.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dot := K.pnl(
		f, Vector2(-17, -17), Vector2(34, 34), K.sb(Color(1, 1, 1, 0.92), 17, K.MINT, 4)
	)
	dot.pivot_offset = Vector2(17, 17)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var loop := f.create_tween().set_loops()
	loop.tween_property(dot, "position:y", -31.0, 0.32).set_trans(Tween.TRANS_SINE)
	loop.parallel().tween_property(dot, "scale", Vector2(1.1, 1.1), 0.32)
	loop.tween_property(dot, "position:y", -17.0, 0.14).set_trans(Tween.TRANS_QUAD)
	loop.parallel().tween_property(dot, "scale", Vector2(0.9, 0.9), 0.14)
	loop.tween_callback(
		func() -> void:
			ripple.scale = Vector2(0.5, 0.5)
			ripple.modulate.a = 1.0
	)
	loop.tween_property(ripple, "scale", Vector2(1.7, 1.7), 0.5).set_trans(Tween.TRANS_CUBIC)
	loop.parallel().tween_property(ripple, "modulate:a", 0.0, 0.5)
	return f


# ------------------------------------------------------------------ the mentor's bubble
func _show_bubble(hole: Rect2) -> void:
	var b := Panel.new()
	b.add_theme_stylebox_override("panel", K.sb(K.CARD, 22, Color(K.WARM, 0.55), 2))
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	b.gui_input.connect(_on_bubble_input)
	add_child(b)
	K.dot(b, Vector2(42, 44), 26, K.WARM)
	K.lbl(b, _guide.left(1), Vector2(16, 24), 28, INK, K.nun9, 52, HORIZONTAL_ALIGNMENT_CENTER)
	K.lbl(b, _guide.to_upper(), Vector2(84, 14), 15, K.WARM, K.nun9)
	K.lbl(
		b,
		"%d / %d" % [_i + 1, _steps.size()],
		Vector2(BW - 120, 14),
		15,
		K.DIM,
		K.nun9,
		100,
		HORIZONTAL_ALIGNMENT_RIGHT
	)
	K.lbl(b, _step["title"], Vector2(84, 34), 23, K.TEXT, K.nun9)
	_text = Label.new()  # wrapped: width set before entering the tree
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.custom_minimum_size = Vector2(BW - 108, 0)
	_text.add_theme_font_override("font", K.nun)
	_text.add_theme_font_size_override("font_size", 19)
	_text.add_theme_color_override("font_color", K.TEXT)
	_text.text = _step["text"]
	b.add_child(_text)
	_text.position = Vector2(84, 68)
	var y := 68.0 + _text.get_line_count() * 26.0 + 14.0
	var wait: String = _step["wait"]
	if wait == "next":
		var nb := K.button(b, "Далее  ›", Vector2(BW - 176, y), Vector2(152, 50), 21, true)
		nb.pressed.connect(_on_next_pressed)
	else:
		var hint := K.lbl(
			b, "●  " + String(_step.get("hint", "")), Vector2(84, y + 10), 20, K.MINT, K.nun9
		)
		var blink := hint.create_tween().set_loops()
		blink.tween_property(hint, "modulate:a", 0.55, 0.5)
		blink.tween_property(hint, "modulate:a", 1.0, 0.5)
	var skip := Button.new()
	skip.flat = true
	skip.focus_mode = Control.FOCUS_NONE
	skip.text = "Пропустить обучение"
	skip.add_theme_font_override("font", K.nun9)
	skip.add_theme_font_size_override("font_size", 15)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		skip.add_theme_color_override(c, K.DIM)
	skip.position = Vector2(80, y + (52.0 if wait != "next" else 12.0))
	if wait == "next":
		skip.position = Vector2(84, y + 12)
	skip.pressed.connect(_on_skip.bind(skip))
	b.add_child(skip)
	var h := y + (64.0 if wait == "next" else 96.0)
	b.size = Vector2(BW, h)
	b.position = _bubble_spot(b.size, hole)
	_bubble = b
	# entrance and the typewriter
	var to_y := b.position.y
	b.position.y += 14
	b.modulate.a = 0.0
	var tw := b.create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(b, "position:y", to_y, 0.3)
	tw.tween_property(b, "modulate:a", 1.0, 0.2)
	_text.visible_ratio = 0.0
	var dur := String(_step["text"]).length() / 55.0
	_type_tw = b.create_tween()
	_type_tw.tween_interval(0.12)
	_type_tw.tween_method(_type, 0.0, 1.0, dur)
	Sfx.play("ping", 1.5, -10.0)


func _type(k: float) -> void:
	var before := int(_text.visible_ratio * 40.0)
	_text.visible_ratio = k
	if int(k * 40.0) != before and int(k * 40.0) % 3 == 0:
		Sfx.play("key", randf_range(1.1, 1.4), -14.0)


func _hide_bubble() -> void:
	if not _bubble:
		return
	var b := _bubble
	_bubble = null
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw := b.create_tween().set_parallel()
	tw.tween_property(b, "modulate:a", 0.0, 0.15)
	tw.tween_property(b, "position:y", b.position.y - 10, 0.15)
	tw.chain().tween_callback(b.queue_free)


## Next to the hole without covering it: preferred side by where the hole is.
func _bubble_spot(bs: Vector2, hole: Rect2) -> Vector2:
	if not hole.has_area():
		return (size - bs) * 0.5
	var c := hole.get_center()
	var gap := 22.0
	var spots := {
		"below": Vector2(c.x - bs.x * 0.5, hole.end.y + gap),
		"above": Vector2(c.x - bs.x * 0.5, hole.position.y - bs.y - gap),
		"right": Vector2(hole.end.x + gap, c.y - bs.y * 0.5),
		"left": Vector2(hole.position.x - bs.x - gap, c.y - bs.y * 0.5),
	}
	var order := ["below", "above", "right", "left"]
	if hole.end.x < 420.0:  # inside the order panel on the left
		order = ["right", "below", "above", "left"]
	elif c.y > size.y * 0.5:
		order = ["above", "below", "right", "left"]
	var keep_out := hole.grow(10.0)
	for k: String in order:
		var p: Vector2 = spots[k]
		p.x = clampf(p.x, 16.0, size.x - bs.x - EDGE_R)
		p.y = clampf(p.y, 16.0, size.y - bs.y - 16.0)
		if not Rect2(p, bs).intersects(keep_out):
			return p
	return Vector2(clampf(c.x - bs.x * 0.5, 16.0, size.x - bs.x - EDGE_R), 16.0)


func _on_bubble_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb and mb.pressed and _type_tw and _type_tw.is_running():
		_type_tw.kill()
		_text.visible_ratio = 1.0


func _on_next_pressed() -> void:
	Sfx.play("deal", 1.3, -4.0)
	_next()


## Enter or Space works as «Далее» (a keyboard, and the capture's scripted input).
func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if not k or not k.pressed or k.echo:
		return
	if k.keycode not in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE]:
		return
	get_viewport().set_input_as_handled()  # never let it reach the room (Enter stands up)
	if _step.get("wait", "") == "tips":
		_finish(false)
	elif _bubble and _step.get("wait", "") == "next":
		_on_next_pressed()


func _on_skip(b: Button) -> void:
	if not _skip_armed:
		_skip_armed = true
		b.text = "Точно? Тапни ещё раз"
		b.add_theme_color_override("font_color", K.BUG)
		return
	_finish(true)


# ------------------------------------------------------------------ the last card: tips
func _show_tips() -> void:
	_move_hole(Rect2())
	_cover.visible = true
	_finger.visible = false
	var tips: Array = _step["tips"]
	var w := 940.0
	var h := 150.0 + tips.size() * 66.0 + 90.0
	var p := K.pnl(self, (size - Vector2(w, h)) * 0.5, Vector2(w, h), K.sb(K.CARD, 26, K.LINE, 2))
	p.pivot_offset = Vector2(w, h) * 0.5
	K.dot(p, Vector2(64, 62), 28, K.WARM)
	K.lbl(p, _guide.left(1), Vector2(36, 42), 30, INK, K.nun9, 56, HORIZONTAL_ALIGNMENT_CENTER)
	K.lbl(p, _guide.to_upper() + " · НАПОСЛЕДОК", Vector2(112, 30), 16, K.WARM, K.nun9)
	K.lbl(p, _step["title"], Vector2(112, 52), 30, K.TEXT, K.nun9)
	var colors := [K.COLD, K.MINT, K.BUG, K.WARM, K.WARM]
	var rows: Array[Control] = []
	for k in tips.size():
		var t: Array = tips[k]
		var r := Control.new()
		r.position = Vector2(40, 124 + k * 66)
		p.add_child(r)
		var col: Color = colors[k % colors.size()]
		K.dot(r, Vector2(22, 24), 20, Color(col, 0.18), col, 2)
		K.lbl(r, t[0], Vector2(2, 10), 22, col, K.nun9, 40, HORIZONTAL_ALIGNMENT_CENTER)
		var l := Label.new()
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(w - 150, 0)
		l.add_theme_font_override("font", K.nun)
		l.add_theme_font_size_override("font_size", 20)
		l.add_theme_color_override("font_color", K.TEXT)
		l.text = t[1]
		r.add_child(l)
		l.position = Vector2(62, 4)
		rows.append(r)
	var go := K.button(
		p, _step.get("button", "Дальше"), Vector2(w * 0.5 - 170, h - 86), Vector2(340, 62), 25, true
	)
	go.pivot_offset = Vector2(170, 31)
	go.pressed.connect(
		func() -> void:
			Sfx.play("done", 1.2)
			_finish(false)
	)
	# entrance: panel springs, tips one by one, confetti
	p.scale = Vector2(0.85, 0.85)
	p.modulate.a = 0.0
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(p, "scale", Vector2.ONE, 0.4)
	tw.tween_property(p, "modulate:a", 1.0, 0.25)
	go.modulate.a = 0.0
	var seq := create_tween()
	seq.tween_interval(0.3)
	for r in rows:
		r.modulate.a = 0.0
		var rx := r.position.x
		r.position.x -= 30
		seq.tween_callback(Sfx.play.bind("tick", 1.2, -6.0))
		seq.tween_property(r, "modulate:a", 1.0, 0.16)
		seq.parallel().tween_property(r, "position:x", rx, 0.22).set_trans(Tween.TRANS_CUBIC)
	seq.tween_property(go, "modulate:a", 1.0, 0.2)
	var breathe := go.create_tween().set_loops()
	breathe.tween_property(go, "scale", Vector2(1.04, 1.04), 0.6).set_trans(Tween.TRANS_SINE)
	breathe.tween_property(go, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_SINE)
	_confetti()
	Sfx.play("star", 1.0)


func _confetti() -> void:
	for col in [K.MINT, K.WARM, K.COLD, K.T_LOGIC]:
		var c := CPUParticles2D.new()
		c.position = Vector2(size.x * 0.5, -20)
		c.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		c.emission_rect_extents = Vector2(size.x * 0.5, 10)
		c.amount = 26
		c.one_shot = true
		c.explosiveness = 0.7
		c.lifetime = 2.6
		c.direction = Vector2(0, 1)
		c.spread = 25.0
		c.initial_velocity_min = 120.0
		c.initial_velocity_max = 260.0
		c.gravity = Vector2(0, 260)
		c.angular_velocity_min = -360.0
		c.angular_velocity_max = 360.0
		c.scale_amount_min = 5.0
		c.scale_amount_max = 9.0
		c.color = col
		add_child(c)
		c.emitting = true
		create_tween().tween_callback(c.queue_free).set_delay(3.0)
