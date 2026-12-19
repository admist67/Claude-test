extends Control
## Look-dev HUD (frames 4 and 5 of the art bible): the room layer (time, order, money and energy,
## a ping, the action prompt) and the code-session layer (turn, intents, a hand of snippet cards).
## Numbers are placeholders until the systems exist.

signal sit_pressed
signal stand_pressed

const K := preload("res://ui/ui_kit.gd")
const BAR_W := 1560.0
const BAR_H := 230.0
const CARD_W := 248.0
const CARD_H := 158.0
const GAP := 18.0

var _room: Control
var _code: Control
var _prompt: Control
var _mode := "room"
var _prompt_on := false
var _cards: Array[Panel] = []
var _bubble: Label


func _ready() -> void:
	K.fonts()
	resized.connect(_build)
	_build()


func set_mode(mode: String) -> void:
	_mode = mode
	_room.visible = mode == "room"
	_code.visible = mode == "code"


func show_prompt(on: bool) -> void:
	_prompt_on = on
	if _prompt:
		_prompt.visible = on


func _build() -> void:
	for c in get_children():
		c.queue_free()
	_room = _layer()
	_code = _layer()
	_build_room(_room)
	_build_code(_code)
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
	K.lbl(order, "Сайт для шаурмичной Ашота", Vector2(22, 32), 23, K.TEXT, K.nun9)
	K.lbl(order, "до пятницы 18:00  ·  12 000 ₽", Vector2(22, 68), 18, K.DIM)
	var money := K.pnl(r, Vector2(w - 298, 24), Vector2(270, 112), K.sb(K.BG, 18))
	K.lbl(money, "3 450 ₽", Vector2(20, 6), 34, K.WARM, K.nun9, 230, HORIZONTAL_ALIGNMENT_RIGHT)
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


func _build_code(r: Control) -> void:
	var w := size.x
	var h := size.y
	var turn := K.pnl(r, Vector2(28, 24), Vector2(300, 96), K.sb(K.BG, 18))
	K.lbl(turn, "19:45", Vector2(20, 6), 36, K.TEXT, K.nun9)
	K.lbl(turn, "ход 1 из 8", Vector2(140, 18), 18, K.DIM, K.nun9)
	K.lbl(turn, "ФОКУС", Vector2(20, 60), 14, K.DIM, K.nun9)
	for i in 3:
		var on := i < 2
		K.dot(
			turn,
			Vector2(104 + i * 30, 68),
			10,
			K.COLD if on else Color(0, 0, 0, 0),
			K.COLD,
			0 if on else 2
		)
	var intents := K.pnl(r, Vector2(w - 388, 24), Vector2(360, 96), K.sb(K.BG, 18))
	K.pnl(intents, Vector2(18, 20), Vector2(6, 22), K.sb(K.BUG, 2))
	K.lbl(intents, "Дедлайн через 2 дня", Vector2(34, 12), 21, K.TEXT, K.nun9)
	K.pnl(intents, Vector2(18, 58), Vector2(6, 22), K.sb(K.WARM, 2))
	K.lbl(intents, "через 2 ч: правки от Ашота", Vector2(34, 52), 19, K.DIM)
	var stand := K.button(r, "‹  Встать", Vector2(w * 0.5 - 80, 24), Vector2(160, 48), 20)
	stand.pressed.connect(stand_pressed.emit)
	# the bottom bar is laid out at 1560 px and scaled down on narrower screens
	var bar := Control.new()
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var s := minf(1.0, w / BAR_W)
	bar.size = Vector2(BAR_W, BAR_H)
	bar.scale = Vector2(s, s)
	bar.position = Vector2((w - BAR_W * s) * 0.5, h - BAR_H * s)
	r.add_child(bar)
	var hand := [
		["Вёрстка", 1, K.T_UI, "+2 Интерфейс", ""],
		["Запрос к базе", 2, K.T_DATA, "+3 Данные", ""],
		["Копипаста", 0, K.T_LOGIC, "+3 Логика", "? прячет баг"],
		["Тест", 1, K.T_QA, "Вскрыть баги", "в одной фиче"],
	]
	var x0 := (BAR_W - (CARD_W * 4 + GAP * 3)) * 0.5
	_cards.clear()
	for i in hand.size():
		var cd: Array = hand[i]
		var c := K.pnl(
			bar,
			Vector2(x0 + i * (CARD_W + GAP), 0),
			Vector2(CARD_W, CARD_H),
			K.sb(K.CARD, 16, K.LINE, 2)
		)
		c.mouse_filter = Control.MOUSE_FILTER_STOP
		c.gui_input.connect(_on_card_input.bind(i))
		K.pnl(c, Vector2(16, 14), Vector2(40, 6), K.sb(cd[2], 3))
		for k in 2:
			var on: bool = k < int(cd[1])
			var ring := Color(1, 1, 1, 0.25)
			K.dot(
				c,
				Vector2(CARD_W - 30 - k * 24, 18),
				8,
				K.COLD if on else Color(0, 0, 0, 0),
				K.COLD if on else ring,
				0 if on else 2
			)
		K.lbl(c, cd[0], Vector2(16, 32), 25, K.TEXT, K.nun9)
		K.lbl(c, cd[3], Vector2(16, 76), 21, cd[2])
		if cd[4] != "":
			K.lbl(c, cd[4], Vector2(16, 108), 18, K.BUG if cd[4].begins_with("?") else K.DIM)
		_cards.append(c)
	_select_card(1)
	var deck := Vector2(x0 - 150, BAR_H - 150)
	K.pnl(bar, Vector2(x0 - 172, BAR_H - 182), Vector2(150, 172), K.sb(K.BG, 18))
	K.pnl(bar, deck + Vector2(10, -10), Vector2(86, 116), K.sb(Color("101430"), 12, K.LINE, 2))
	K.pnl(bar, deck, Vector2(86, 116), K.sb(K.CARD, 12, K.LINE, 2))
	K.lbl(bar, "6", deck + Vector2(0, 26), 40, K.TEXT, K.nun9, 86, HORIZONTAL_ALIGNMENT_CENTER)
	K.lbl(
		bar, "колода", deck + Vector2(-10, 118), 15, K.DIM, K.nun9, 106, HORIZONTAL_ALIGNMENT_CENTER
	)
	var dx := x0 + CARD_W * 4 + GAP * 3 + 40
	K.pnl(bar, Vector2(dx - 18, BAR_H - 182), Vector2(206, 172), K.sb(K.BG, 18))
	K.lbl(bar, "сброс 3", Vector2(dx, BAR_H - 170), 17, K.DIM, K.nun9)
	var debt := K.pnl(
		bar, Vector2(dx, BAR_H - 136), Vector2(150, 36), K.sb(Color(K.BUG, 0.16), 18, K.BUG, 2)
	)
	K.lbl(debt, "техдолг ×1", Vector2(0, 5), 17, K.BUG, K.nun9, 150, HORIZONTAL_ALIGNMENT_CENTER)
	var build := K.button(bar, "Сборка  ▶", Vector2(dx, BAR_H - 80), Vector2(170, 52), 23, true)
	build.pressed.connect(_soon)
	_bubble = K.lbl(
		r,
		"Код-сессия оживёт в следующей сборке",
		Vector2(0, h - BAR_H * s - 34),
		20,
		K.TEXT,
		K.nun9,
		w,
		HORIZONTAL_ALIGNMENT_CENTER
	)
	_bubble.add_theme_color_override("font_outline_color", Color("141830"))
	_bubble.add_theme_constant_override("outline_size", 8)
	_bubble.modulate.a = 0.0


func _on_card_input(event: InputEvent, i: int) -> void:
	var mb := event as InputEventMouseButton
	if mb and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		_select_card(i)


func _select_card(sel: int) -> void:
	for i in _cards.size():
		var c := _cards[i]
		var on := i == sel
		var st := K.sb(K.CARD, 16, K.MINT if on else K.LINE, 3 if on else 2)
		if on:
			st.shadow_color = Color(K.MINT, 0.35)
			st.shadow_size = 16
		c.add_theme_stylebox_override("panel", st)
		c.position.y = BAR_H - CARD_H - 26.0 - (26.0 if on else 0.0)


func _soon() -> void:
	var tw := create_tween()
	tw.tween_property(_bubble, "modulate:a", 1.0, 0.2)
	tw.tween_interval(1.8)
	tw.tween_property(_bubble, "modulate:a", 0.0, 0.4)
