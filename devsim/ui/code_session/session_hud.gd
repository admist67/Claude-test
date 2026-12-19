extends Control
## The top bar of the code session: clock, hour of the order, focus pips; the deadline and the
## next intent (client edits, a call) two hours ahead; the balance, where the pay flies in.

const K := preload("res://ui/ui_kit.gd")

var _time: Label
var _turn: Label
var _pips: Control
var _lines: Array[Label] = []
var _wallet: Panel
var _money: Label


func setup() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var solid := Color(K.BG, 0.95)
	var tp := K.pnl(self, Vector2(420, 20), Vector2(296, 84), K.sb(solid, 18))
	_time = K.lbl(tp, "", Vector2(18, 4), 36, K.TEXT, K.nun9)
	_time.pivot_offset = Vector2(50, 22)
	_turn = K.lbl(tp, "", Vector2(130, 14), 18, K.DIM, K.nun9)
	K.lbl(tp, "ФОКУС", Vector2(18, 54), 14, K.DIM, K.nun9)
	_pips = Control.new()
	_pips.position = Vector2(92, 62)
	tp.add_child(_pips)
	var ip := K.pnl(self, Vector2(728, 20), Vector2(500, 84), K.sb(solid, 18))
	K.pnl(ip, Vector2(18, 16), Vector2(6, 22), K.sb(K.BUG, 2))
	K.pnl(ip, Vector2(18, 52), Vector2(6, 22), K.sb(K.WARM, 2))
	_lines.append(K.lbl(ip, "", Vector2(36, 9), 21, K.TEXT, K.nun9))
	_lines.append(K.lbl(ip, "", Vector2(36, 45), 19, K.DIM, K.nun))
	_wallet = K.pnl(self, Vector2(1240, 20), Vector2(184, 84), K.sb(solid, 18))
	_wallet.pivot_offset = Vector2(92, 42)
	K.lbl(_wallet, "БАЛАНС", Vector2(18, 12), 14, K.DIM, K.nun9)
	_money = K.lbl(
		_wallet, "", Vector2(10, 34), 28, K.WARM, K.nun9, 156, HORIZONTAL_ALIGNMENT_RIGHT
	)
	set_money(Profile.money)


func set_money(n: int) -> void:
	_money.text = Profile.rub(n)


func wallet_rect() -> Rect2:
	return Rect2(_wallet.position, _wallet.size)


## The pay of an order: coins arc from `from` into the wallet, then the number rolls up.
func pay_in(from: Vector2, before: int, after: int) -> void:
	var to := _wallet.position + Vector2(120, 50)
	var n := 9
	for i in n:
		var coin := Control.new()
		coin.position = from + Vector2(randf_range(-30, 30), randf_range(-14, 14))
		add_child(coin)
		K.dot(coin, Vector2.ZERO, 10, K.WARM, Color("b06a1c"), 2)
		coin.scale = Vector2.ZERO
		var mid := (coin.position + to) * 0.5 + Vector2(randf_range(-60, 60), -140)
		var start := coin.position
		var tw := coin.create_tween()
		tw.tween_interval(i * 0.06)
		tw.tween_property(coin, "scale", Vector2.ONE, 0.12).set_trans(Tween.TRANS_BACK)
		(
			tw
			. tween_method(
				func(k: float) -> void: coin.position = start.lerp(mid, k).lerp(mid.lerp(to, k), k),
				0.0,
				1.0,
				0.55
			)
			. set_trans(Tween.TRANS_SINE)
		)
		tw.tween_callback(_coin_in.bind(i))
		tw.tween_callback(coin.queue_free)
	var roll := create_tween()
	roll.tween_interval(0.7 + n * 0.06)
	roll.tween_method(
		func(k: float) -> void: set_money(roundi(lerpf(before, after, k))), 0.0, 1.0, 0.6
	)


func _coin_in(i: int) -> void:
	Sfx.play("coin", 1.0 + i * 0.05, -6.0)
	_wallet.scale = Vector2(1.08, 1.08)
	create_tween().tween_property(_wallet, "scale", Vector2.ONE, 0.12)


func refresh(s: CodeSession) -> void:
	_time.text = s.clock()
	_turn.text = "час %d из %d" % [s.turn, s.hours()]
	pips(s)
	var left := s.hours() - s.turn
	_lines[0].text = (
		"Последний час до дедлайна!" if left == 0 else "Дедлайн через %d ч" % (left + 1)
	)
	var up := s.upcoming(2)
	if up.is_empty():
		_lines[1].text = "%s онлайн, ждёт сайт" % s.order["client"]
	else:
		var it: Dictionary = up[0]
		_lines[1].text = "через %d ч: %s" % [int(it["hour"]) - s.turn, it["text"]]


## Focus pips: blue for the hour's focus, warm for extra from coffee.
func pips(s: CodeSession) -> void:
	var base := s.tuning.focus_per_turn
	for c in _pips.get_children():
		c.free()
	for i in maxi(s.focus, base):
		var on := i < s.focus
		var col := K.COLD if i < base else K.WARM
		K.dot(_pips, Vector2(i * 28, 0), 10, col if on else Color(0, 0, 0, 0), col, 0 if on else 2)


## A new hour: the clock jumps with a small punch.
func tick(s: CodeSession) -> void:
	refresh(s)
	_time.scale = Vector2(1.25, 1.25)
	create_tween().tween_property(_time, "scale", Vector2.ONE, 0.2).set_trans(Tween.TRANS_BACK)
