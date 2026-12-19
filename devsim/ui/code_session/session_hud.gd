extends Control
## The top bar of the code session: clock, hour of the order, focus pips; the deadline and the
## next intent (client edits, a call) two hours ahead.

const K := preload("res://ui/ui_kit.gd")

var _time: Label
var _turn: Label
var _pips: Control
var _lines: Array[Label] = []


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
	var ip := K.pnl(self, Vector2(728, 20), Vector2(696, 84), K.sb(solid, 18))
	K.pnl(ip, Vector2(18, 16), Vector2(6, 22), K.sb(K.BUG, 2))
	K.pnl(ip, Vector2(18, 52), Vector2(6, 22), K.sb(K.WARM, 2))
	_lines.append(K.lbl(ip, "", Vector2(36, 9), 21, K.TEXT, K.nun9))
	_lines.append(K.lbl(ip, "", Vector2(36, 45), 19, K.DIM, K.nun))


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
