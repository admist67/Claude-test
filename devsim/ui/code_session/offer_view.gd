extends Control
## A new order arrives from the exchange: the client's message, the spec (features and how much
## work each is), the deadline and the pay, and "Принять заказ". It slides in like a message.

signal accepted

const K := preload("res://ui/ui_kit.gd")
const CardView := preload("res://ui/code_session/card_view.gd")
const W := 860.0

var _panel: Panel
var _h := 580.0
var _rects := {}  # name -> Rect2 in frame coordinates, for the tutorial's spotlight
var _accept: Button


func open(order: Dictionary, features: Array[Dictionary], frame_size: Vector2) -> void:
	size = frame_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.03, 0.08, 0.0)
	dim.size = frame_size
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	_h = 462.0 + features.size() * 40.0
	var origin := (frame_size - Vector2(W, _h)) * 0.5
	_panel = K.pnl(self, origin, Vector2(W, _h), K.sb(K.CARD, 26, K.LINE, 2))
	_panel.pivot_offset = Vector2(W, _h) * 0.5
	var head := K.pnl(_panel, Vector2(28, 24), Vector2(200, 30), K.sb(K.MINT, 15))
	K.lbl(
		head,
		"НОВЫЙ ЗАКАЗ",
		Vector2(0, 3),
		16,
		Color("10231c"),
		K.nun9,
		200,
		HORIZONTAL_ALIGNMENT_CENTER
	)
	K.lbl(_panel, "КодБиржа · сейчас", Vector2(244, 28), 17, K.DIM, K.nun9)
	# the client and the message
	var client := String(order["client"])
	var who := Control.new()
	who.position = Vector2(28, 74)
	_panel.add_child(who)
	K.dot(who, Vector2(32, 32), 30, K.T_NET)
	K.lbl(
		who,
		client.left(1),
		Vector2(4, 12),
		30,
		Color("2a1d22"),
		K.nun9,
		56,
		HORIZONTAL_ALIGNMENT_CENTER
	)
	var msg := K.pnl(_panel, Vector2(104, 70), Vector2(W - 132, 92), K.sb(K.BG, 18))
	K.lbl(msg, client, Vector2(18, 8), 16, K.T_NET, K.nun9)
	K.lbl(msg, order.get("brief_title", ""), Vector2(18, 28), 21, K.TEXT, K.nun9)
	var say := K.lbl(msg, order.get("brief_say", ""), Vector2(18, 58), 17, K.DIM, K.nun)
	say.clip_text = true
	say.size.x = W - 168
	_rects["offer:client"] = Rect2(origin + Vector2(20, 64), Vector2(W - 40, 104))
	# the spec
	K.lbl(_panel, order["title"], Vector2(28, 178), 28, K.TEXT, K.nun9)
	K.lbl(_panel, "ТЗ", Vector2(28, 222), 15, K.COLD, K.nun9)
	var most := 1
	for f in features:
		most = maxi(most, int(f["need"]))
	var rows: Array[Control] = []
	for k in features.size():
		var f := features[k]
		var r := Control.new()
		r.position = Vector2(28, 246 + k * 40)
		_panel.add_child(r)
		var col := CardView.type_color(f["type"])
		K.dot(r, Vector2(9, 15), 7, col)
		K.lbl(r, f["name"], Vector2(26, 2), 21, K.TEXT, K.nun9)
		var bw := 300.0 * float(f["need"]) / most
		K.pnl(r, Vector2(380, 9), Vector2(bw, 12), K.sb(Color(col, 0.85), 6))
		K.lbl(r, "%d" % int(f["need"]), Vector2(390 + bw, 0), 19, K.DIM, K.mono)
		rows.append(r)
	var tz_h := features.size() * 40.0 + 30.0
	_rects["offer:tz"] = Rect2(origin + Vector2(20, 216), Vector2(W - 40, tz_h))
	# deadline and pay
	var y := 252.0 + features.size() * 40.0 + 12.0
	var hours := int(order["hours"])
	var end_h := (int(order["start_hour"]) + hours) % 24
	var term := K.pnl(_panel, Vector2(28, y), Vector2(392, 84), K.sb(K.BG, 16))
	K.lbl(term, "СРОК", Vector2(18, 10), 15, K.BUG, K.nun9)
	K.lbl(term, "%d ч · до %02d:00" % [hours, end_h], Vector2(18, 32), 28, K.TEXT, K.nun9)
	var pay := K.pnl(_panel, Vector2(440, y), Vector2(392, 84), K.sb(K.BG, 16))
	K.lbl(pay, "ОПЛАТА", Vector2(18, 10), 15, K.WARM, K.nun9)
	var price := K.lbl(pay, "0 ₽", Vector2(18, 32), 28, K.WARM, K.nun9)
	K.lbl(pay, "больше за 5★ и скорость", Vector2(180, 42), 15, K.DIM, K.nun)
	_rects["offer:terms"] = Rect2(origin + Vector2(20, y - 8), Vector2(W - 40, 100))
	_accept = K.button(
		_panel, "Принять заказ", Vector2(W * 0.5 - 150, _h - 84), Vector2(300, 62), 26, true
	)
	_accept.pivot_offset = Vector2(150, 31)
	_accept.pressed.connect(_on_accept)
	_rects["offer:accept"] = Rect2(origin + Vector2(W * 0.5 - 160, _h - 92), Vector2(320, 78))
	_rects["offer"] = Rect2(origin, Vector2(W, _h))
	_enter(dim, who, msg, rows, price, int(order["price"]))


func rect_of(target: String) -> Rect2:
	return _rects.get(target, Rect2())


## Slides in from the right like a message; the client pops, the spec lines follow one by one,
## the price counts up and the button breathes.
func _enter(
	dim: ColorRect, who: Control, msg: Panel, rows: Array[Control], price: Label, sum: int
) -> void:
	var px := _panel.position.x
	_panel.position.x += 120
	_panel.modulate.a = 0.0
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(dim, "color:a", 0.6, 0.3)
	tw.tween_property(_panel, "position:x", px, 0.4)
	tw.tween_property(_panel, "modulate:a", 1.0, 0.25)
	Sfx.play("ping")
	who.scale = Vector2.ZERO
	who.pivot_offset = Vector2(32, 32)
	msg.modulate.a = 0.0
	var seq := create_tween()
	seq.tween_interval(0.25)
	seq.tween_property(who, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK)
	seq.tween_property(msg, "modulate:a", 1.0, 0.2)
	for r in rows:
		r.modulate.a = 0.0
		var rx := r.position.x
		r.position.x -= 24
		seq.tween_callback(Sfx.play.bind("tick", 1.3, -8.0))
		seq.tween_property(r, "modulate:a", 1.0, 0.12)
		seq.parallel().tween_property(r, "position:x", rx, 0.16).set_trans(Tween.TRANS_CUBIC)
	seq.tween_method(
		func(k: float) -> void: price.text = Profile.rub(roundi(sum * k)), 0.0, 1.0, 0.5
	)
	seq.tween_callback(Sfx.play.bind("coin", 1.2, -6.0))
	var breathe := create_tween().set_loops()
	breathe.tween_property(_accept, "scale", Vector2(1.04, 1.04), 0.6).set_trans(Tween.TRANS_SINE)
	breathe.tween_property(_accept, "scale", Vector2.ONE, 0.6).set_trans(Tween.TRANS_SINE)


func _on_accept() -> void:
	_accept.disabled = true
	Sfx.play("done", 1.1)
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN)
	tw.tween_property(_panel, "scale", Vector2(0.92, 0.92), 0.2)
	tw.tween_property(self, "modulate:a", 0.0, 0.22)
	tw.chain().tween_callback(accepted.emit)
	tw.chain().tween_callback(queue_free)
