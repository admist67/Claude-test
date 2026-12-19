extends Control
## The order is handed over: stars pop one by one, the money rolls up, the client's review.

signal again_pressed
signal leave_pressed

const K := preload("res://ui/ui_kit.gd")
const W := 760.0
const H := 470.0

var _money: Label
var _star_nodes: Array[Node2D] = []
var _origin := Vector2.ZERO


func show_result(
	r: Dictionary, client: String, frame_size: Vector2, leave_text: String, buttons := true
) -> void:
	for c in get_children():
		c.queue_free()
	_star_nodes.clear()
	size = frame_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.03, 0.03, 0.08, 0.0)
	dim.size = frame_size
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	_origin = (frame_size - Vector2(W, H)) * 0.5
	var p := K.pnl(self, _origin, Vector2(W, H), K.sb(K.CARD, 26, K.LINE, 2))
	p.pivot_offset = Vector2(W, H) * 0.5
	var title := "Дедлайн — сдаём как есть" if r["deadline"] else "Заказ сдан!"
	K.lbl(p, title, Vector2(0, 26), 34, K.TEXT, K.nun9, W, HORIZONTAL_ALIGNMENT_CENTER)
	var stars: float = r["stars"]
	for i in 5:
		var fill := clampf(stars - i, 0.0, 1.0)
		var s := _star(p, Vector2(W * 0.5 + (i - 2) * 74, 122), 28.0, fill)
		s.scale = Vector2.ZERO
		_star_nodes.append(s)
	var lines := ["Готово: %d из %d" % [r["done"], r["need"]]]
	if r["hidden"] > 0:
		lines.append("%s нашёл скрытых багов: %d" % [client, r["hidden"]])
	if r["known"] > 0:
		lines.append("Найдено, но не исправлено: %d" % r["known"])
	if r["hidden"] == 0 and r["known"] == 0:
		lines.append("Ни одного бага!")
	if r["early"] > 0:
		lines.append("Раньше срока на %d ч — бонус" % r["early"])
	K.lbl(p, "\n".join(lines), Vector2(56, 176), 21, K.DIM, K.nun, W - 112)
	_money = K.lbl(
		p, "+0 ₽", Vector2(56, 176), 40, K.WARM, K.nun9, W - 112, HORIZONTAL_ALIGNMENT_RIGHT
	)
	var bubble := K.pnl(p, Vector2(40, 304), Vector2(W - 80, 74), K.sb(K.BG, 18))
	K.dot(bubble, Vector2(38, 37), 22, K.T_NET)
	K.lbl(
		bubble,
		client.left(1),
		Vector2(16, 18),
		24,
		Color("2a1d22"),
		K.nun9,
		44,
		HORIZONTAL_ALIGNMENT_CENTER
	)
	var rv := Label.new()  # wrapped: width set before entering the tree
	rv.text = "«%s»" % r["review"]
	rv.position = Vector2(74, 10)
	rv.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rv.custom_minimum_size = Vector2(W - 190, 0)
	rv.add_theme_font_override("font", K.nun)
	rv.add_theme_font_size_override("font_size", 20)
	rv.add_theme_color_override("font_color", K.TEXT)
	bubble.add_child(rv)
	var again := K.button(p, "Ещё заказ", Vector2(W * 0.5 + 10, H - 74), Vector2(230, 56), 24, true)
	again.pressed.connect(again_pressed.emit)
	again.visible = buttons
	if leave_text != "" and buttons:
		var leave := K.button(p, leave_text, Vector2(W * 0.5 - 240, H - 74), Vector2(230, 56), 24)
		leave.pressed.connect(leave_pressed.emit)
	# entrance: dim, panel springs up, stars one by one, money rolls
	p.scale = Vector2(0.85, 0.85)
	p.modulate.a = 0.0
	var tw := create_tween().set_parallel()
	tw.tween_property(dim, "color:a", 0.6, 0.3)
	tw.tween_property(p, "modulate:a", 1.0, 0.25)
	tw.tween_property(p, "scale", Vector2.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(
		Tween.EASE_OUT
	)
	var seq := create_tween()
	seq.tween_interval(0.4)
	for i in 5:
		var s := _star_nodes[i]
		var lit := stars - i > 0.0
		seq.tween_callback(
			func() -> void:
				Sfx.play("star" if lit else "tick", 1.0 + i * 0.12, 0.0 if lit else -10.0)
		)
		seq.tween_property(s, "scale", Vector2.ONE, 0.15).set_trans(Tween.TRANS_BACK).set_ease(
			Tween.EASE_OUT
		)
	seq.tween_method(_roll.bind(int(r["money"])), 0.0, 1.0, 0.8)
	seq.tween_callback(Sfx.play.bind("coin"))


## Spots for the tutorial's spotlight and the coins' flight, in frame coordinates.
func rect_of(target: String) -> Rect2:
	match target:
		"result:stars":
			return Rect2(_origin + Vector2(W * 0.5 - 210, 76), Vector2(420, 96))
		"result:money":
			return Rect2(_origin + Vector2(W - 300, 168), Vector2(260, 64))
	return Rect2(_origin, Vector2(W, H))


func money_point() -> Vector2:
	return _origin + Vector2(W - 120, 200)


func _roll(k: float, total: int) -> void:
	_money.text = "+%s ₽" % _thousands(roundi(total * k))


static func _thousands(n: int) -> String:
	var s := str(n)
	var out := ""
	while s.length() > 3:
		out = " " + s.right(3) + out
		s = s.left(s.length() - 3)
	return s + out


## A five-point star; `fill` 0..1 colors it from the left (half stars for 0.5).
func _star(parent: Control, center: Vector2, r: float, fill: float) -> Node2D:
	var root := Node2D.new()
	root.position = center
	parent.add_child(root)
	var pts := PackedVector2Array()
	for k in 10:
		var a := -PI / 2.0 + k * PI / 5.0
		pts.append(Vector2(cos(a), sin(a)) * (r if k % 2 == 0 else r * 0.45))
	var back := Polygon2D.new()
	back.polygon = pts
	back.color = Color(1, 1, 1, 0.1)
	root.add_child(back)
	if fill > 0.0:
		var clip := Control.new()
		clip.clip_contents = true
		clip.position = Vector2(-r, -r)
		clip.size = Vector2(2.0 * r * fill, 2.0 * r)
		root.add_child(clip)
		var front := Polygon2D.new()
		front.polygon = pts
		front.color = K.WARM
		front.position = Vector2(r, r)
		clip.add_child(front)
	return root
