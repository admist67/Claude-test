extends Control
## The room HUD (art bible frame 4): time, order, money and energy, a ping, the action prompt.
## Hidden while seated: the code session (ui/code_session) takes the screen. The balance and the
## order are real; time, energy and the ping are placeholders until M02 and M04.

signal sit_pressed

const K := preload("res://ui/ui_kit.gd")

var _room: Control
var _prompt: Control
var _mode := "room"
var _prompt_on := false
var _money := 0
var _order_title := "Новый заказ ждёт"
var _order_sub := "Сядь за компьютер — КодБиржа"


func _ready() -> void:
	K.fonts()
	resized.connect(_build)
	_build()


func set_mode(mode: String) -> void:
	_mode = mode
	_room.visible = mode == "room"


func set_money(n: int) -> void:
	_money = n
	_build()


func set_order(title: String, sub: String) -> void:
	_order_title = title
	_order_sub = sub
	_build()


func show_prompt(on: bool) -> void:
	_prompt_on = on
	if _prompt:
		_prompt.visible = on


func _build() -> void:
	for c in get_children():
		c.queue_free()
	_room = _layer()
	_build_room(_room)
	set_mode(_mode)
	show_prompt(_prompt_on)


func _layer() -> Control:
	var c := Control.new()
	c.size = size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(c)
	return c


func _build_room(r: Control) -> void:
	var w := size.x
	var h := size.y
	var clock := K.pnl(r, Vector2(28, 24), Vector2(292, 84), K.sb(K.BG, 18))
	K.lbl(clock, "19:40", Vector2(20, 6), 44, K.TEXT, K.nun9)
	K.lbl(clock, "ЧЕТВЕРГ", Vector2(150, 14), 15, K.DIM, K.nun9)
	K.lbl(clock, "день 3 · вечер", Vector2(150, 38), 18, K.WARM)
	var order := K.pnl(r, Vector2(28, 120), Vector2(410, 112), K.sb(K.BG, 18))
	K.pnl(order, Vector2(0, 18), Vector2(5, 76), K.sb(K.COLD, 2))
	K.lbl(order, "ЗАКАЗ", Vector2(22, 10), 15, K.COLD, K.nun9)
	K.lbl(order, _order_title, Vector2(22, 32), 23, K.TEXT, K.nun9)
	K.lbl(order, _order_sub, Vector2(22, 68), 18, K.DIM)
	var money := K.pnl(r, Vector2(w - 298, 24), Vector2(270, 112), K.sb(K.BG, 18))
	K.lbl(
		money,
		Profile.rub(_money),
		Vector2(20, 6),
		34,
		K.WARM,
		K.nun9,
		230,
		HORIZONTAL_ALIGNMENT_RIGHT
	)
	K.lbl(money, "ЭНЕРГИЯ", Vector2(20, 60), 14, K.DIM, K.nun9)
	K.lbl(money, "62", Vector2(20, 54), 20, K.WARM, K.nun9, 230, HORIZONTAL_ALIGNMENT_RIGHT)
	K.pbar(money, Vector2(20, 86), Vector2(230, 10), 0.62, K.WARM)
	var ping := K.pnl(r, Vector2(w - 458, 150), Vector2(430, 96), K.sb(K.BG, 18, K.LINE, 2))
	K.dot(ping, Vector2(46, 46), 26, K.T_NET)
	K.lbl(ping, "А", Vector2(20, 26), 26, Color("2a1d22"), K.nun9, 52, HORIZONTAL_ALIGNMENT_CENTER)
	K.lbl(ping, "ПИНГ  ·  Ашот", Vector2(86, 12), 15, K.DIM, K.nun9)
	K.lbl(
		ping, "Брат, к пятнице успеешь?\nКнопку «Заказать» — большую!", Vector2(86, 34), 18, K.TEXT
	)
	K.dot(r, Vector2(w * 0.5, h * 0.5), 4, Color(K.TEXT, 0.85))
	# the action: a prompt under the crosshair and the big round button, both tappable
	_prompt = Control.new()
	_prompt.size = size
	_prompt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.add_child(_prompt)
	var pr := K.button(
		_prompt,
		"     Сесть за компьютер",
		Vector2(w * 0.5 - 160, h * 0.5 + 34),
		Vector2(320, 54),
		22
	)
	pr.add_theme_stylebox_override("normal", K.sb(K.BG, 27, Color(K.MINT, 0.5), 2))
	pr.add_theme_color_override("font_color", K.TEXT)
	K.dot(pr, Vector2(30, 27), 14, Color(0, 0, 0, 0), K.MINT, 3)
	K.dot(pr, Vector2(30, 27), 6, K.MINT)
	pr.pressed.connect(sit_pressed.emit)
	var act := K.button(_prompt, "СЕСТЬ", Vector2(w - 244, h - 244), Vector2(148, 148), 24)
	act.pressed.connect(sit_pressed.emit)
	# the phone: not available yet, so no mint
	K.dot(r, Vector2(w - 330, h - 92), 44, Color(K.BG, 0.6), Color(1, 1, 1, 0.3), 2)
	K.pnl(r, Vector2(w - 341, h - 110), Vector2(22, 36), K.sb(Color(0, 0, 0, 0), 6, K.TEXT, 3))
	K.lbl(
		r, "телефон", Vector2(w - 380, h - 44), 15, K.DIM, K.nun9, 100, HORIZONTAL_ALIGNMENT_CENTER
	)
