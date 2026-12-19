extends Control
## The client's short brief before the first order of a run: the goal and the few rules that
## matter, in five lines, then "Погнали".

signal closed

const K := preload("res://ui/ui_kit.gd")
const W := 820.0
const H := 520.0


func open(order: Dictionary, frame_size: Vector2) -> void:
	size = frame_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.03, 0.08, 0.55)
	dim.size = frame_size
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	var p := K.pnl(
		self, (frame_size - Vector2(W, H)) * 0.5, Vector2(W, H), K.sb(K.CARD, 26, K.LINE, 2)
	)
	p.pivot_offset = Vector2(W, H) * 0.5
	var client := String(order["client"])
	K.dot(p, Vector2(64, 62), 28, K.T_NET)
	K.lbl(
		p,
		client.left(1),
		Vector2(36, 42),
		30,
		Color("2a1d22"),
		K.nun9,
		56,
		HORIZONTAL_ALIGNMENT_CENTER
	)
	K.lbl(p, client.to_upper() + " · ЗАКАЗЧИК", Vector2(112, 30), 16, K.T_NET, K.nun9)
	K.lbl(p, order["brief_title"], Vector2(112, 52), 28, K.TEXT, K.nun9)
	var y := 124.0
	var icons := ["▮", "◆", "?", "★", "▶"]
	var colors := [K.COLD, K.COLD, K.BUG, K.WARM, K.MINT]
	var lines: Array = order["brief"]
	for i in lines.size():
		K.lbl(p, icons[i % icons.size()], Vector2(48, y), 22, colors[i % colors.size()], K.nun9)
		var l := Label.new()  # wrapped: width set before entering the tree
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(W - 140, 0)
		l.add_theme_font_override("font", K.nun)
		l.add_theme_font_size_override("font_size", 21)
		l.add_theme_color_override("font_color", K.TEXT)
		l.text = lines[i]
		p.add_child(l)
		l.position = Vector2(84, y - 2)
		y += l.get_line_count() * 28.0 + 12.0
	var go := K.button(p, "Погнали", Vector2(W * 0.5 - 130, H - 84), Vector2(260, 60), 26, true)
	go.pressed.connect(_close)
	p.scale = Vector2(0.9, 0.9)
	p.modulate.a = 0.0
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(p, "scale", Vector2.ONE, 0.3)
	tw.tween_property(p, "modulate:a", 1.0, 0.2)
	Sfx.play("ping")


func _close() -> void:
	Sfx.play("deal", 1.2)
	var tw := create_tween()
	tw.tween_property(self, "modulate:a", 0.0, 0.18)
	tw.tween_callback(closed.emit)
	tw.tween_callback(queue_free)
