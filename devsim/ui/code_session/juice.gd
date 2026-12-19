extends Node
## Feedback for the code session, drawn into the screen frame: rising text, a pill that flies to
## the deck, a frame shake, a card wobble, a particle burst, a ping bubble, a small star.

const K := preload("res://ui/ui_kit.gd")

var frame: Control


func text(t: String, pos: Vector2, c: Color, fs: int) -> void:
	var l := K.lbl(frame, t, pos, fs, c, K.nun9)
	l.add_theme_color_override("font_outline_color", Color("141830"))
	l.add_theme_constant_override("outline_size", 8)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tw := create_tween().set_parallel()
	tw.tween_property(l, "position:y", pos.y - 40.0, 0.6).set_ease(Tween.EASE_OUT)
	tw.tween_property(l, "modulate:a", 0.0, 0.25).set_delay(0.45)
	tw.chain().tween_callback(l.queue_free)


func fly(t: String, from: Vector2, to: Vector2, c: Color) -> void:
	var p := K.pnl(frame, from, Vector2(170, 34), K.sb(Color(c, 0.2), 17, c, 2))
	K.lbl(p, t, Vector2(0, 4), 18, c, K.nun9, 170, HORIZONTAL_ALIGNMENT_CENTER)
	var tw := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	tw.tween_interval(0.25)
	tw.tween_property(p, "position", to - Vector2(85, 17), 0.45)
	tw.parallel().tween_property(p, "modulate:a", 0.0, 0.2).set_delay(0.3)
	tw.tween_callback(p.queue_free)


## Shakes the whole frame, decaying over 150 ms.
func shake(px: float) -> void:
	if px <= 0.0:
		return
	var base := frame.position
	var tw := create_tween()
	for i in 6:
		var k := 1.0 - i / 6.0
		var off := Vector2(randf_range(-px, px), randf_range(-px, px)) * k
		tw.tween_property(frame, "position", base + off, 0.025)
	tw.tween_property(frame, "position", base, 0.025)


func wobble(n: Control) -> void:
	var x := n.position.x
	var tw := create_tween()
	for d in [8.0, -8.0, 5.0, -3.0, 0.0]:
		tw.tween_property(n, "position:x", x + d, 0.03)


func burst(pos: Vector2, c: Color) -> void:
	var p := CPUParticles2D.new()
	p.position = pos
	p.emitting = false
	p.one_shot = true
	p.amount = 26
	p.lifetime = 0.7
	p.explosiveness = 1.0
	p.direction = Vector2.UP
	p.spread = 180.0
	p.initial_velocity_min = 160.0
	p.initial_velocity_max = 340.0
	p.gravity = Vector2(0, 520)
	p.scale_amount_min = 4.0
	p.scale_amount_max = 8.0
	p.color = c
	frame.add_child(p)
	p.emitting = true
	create_tween().tween_callback(p.queue_free).set_delay(1.2)


## A ping from someone: slides in over the editor, stays ~2.6 s.
func bubble(who: String, say: String, c: Color) -> void:
	var b := K.pnl(frame, Vector2(560, 132), Vector2(860, 84), K.sb(K.BG, 20, K.LINE, 2))
	K.dot(b, Vector2(44, 42), 26, c)
	var ink := Color("2a1d22")
	K.lbl(b, who.left(1), Vector2(18, 22), 26, ink, K.nun9, 52, HORIZONTAL_ALIGNMENT_CENTER)
	K.lbl(b, "ПИНГ · " + who, Vector2(86, 8), 15, K.DIM, K.nun9)
	var l := K.lbl(b, say, Vector2(86, 30), 20, K.TEXT, K.nun, 760)
	l.clip_text = true
	b.modulate.a = 0.0
	b.position.y -= 20
	var tw := create_tween()
	tw.tween_property(b, "modulate:a", 1.0, 0.18)
	tw.parallel().tween_property(b, "position:y", 132.0, 0.25).set_trans(Tween.TRANS_BACK)
	tw.tween_interval(2.6)
	tw.tween_property(b, "modulate:a", 0.0, 0.3)
	tw.tween_callback(b.queue_free)


## A five-point star filled from the left by `fill` 0..1 (half stars for 0.5).
static func star(parent: Control, center: Vector2, r: float, fill: float) -> void:
	var pts := PackedVector2Array()
	for k in 10:
		var a := -PI / 2.0 + k * PI / 5.0
		pts.append(center + Vector2(cos(a), sin(a)) * (r if k % 2 == 0 else r * 0.45))
	var back := Polygon2D.new()
	back.polygon = pts
	back.color = Color(1, 1, 1, 0.12)
	parent.add_child(back)
	if fill > 0.0:
		var clip := Control.new()
		clip.clip_contents = true
		clip.position = center - Vector2(r, r)
		clip.size = Vector2(2.0 * r * fill, 2.0 * r)
		parent.add_child(clip)
		var front := Polygon2D.new()
		front.polygon = pts
		front.position = -(center - Vector2(r, r))
		front.color = K.WARM
		clip.add_child(front)
