extends Control
## The IDE on the hero's monitor (lives in a SubViewport, drawn on the screen mesh).
## Laid out at 1600x912 and scaled to the viewport. The last line types itself in a loop,
## then the snippet popup opens: the same four snippets as the hand of cards.

const K := preload("res://ui/ui_kit.gd")
const DESIGN := Vector2(1600, 912)
const LH := 38.0  # line height
const Y0 := 78.0
const CODE_X := 530.0
const CHAR_W := 15.0  # JetBrains Mono at 25 px
const TYPE_S := 2.4  # seconds to type the last line
const HOLD_S := 3.2  # popup open before the loop starts again

var _last: RichTextLabel
var _cursor: Panel
var _popup: Control
var _status: Label
var _t := 0.0


func _ready() -> void:
	K.fonts()
	size = DESIGN
	var vp := get_viewport()
	if vp is SubViewport:
		scale = Vector2((vp as SubViewport).size) / DESIGN
	_build()


func _process(delta: float) -> void:
	_t = fmod(_t + delta, TYPE_S + HOLD_S)
	var total := _last.get_total_character_count()
	var shown := mini(total, int(total * _t / TYPE_S))
	_last.visible_characters = shown
	_cursor.position.x = CODE_X + shown * CHAR_W
	_cursor.visible = _t < TYPE_S or fmod(_t, 1.0) < 0.6
	_popup.visible = _t >= TYPE_S
	_status.text = "Ln 19, Col %d   UTF-8   JavaScript" % (shown + 1)


func _build() -> void:
	var w := DESIGN.x
	var h := DESIGN.y
	K.pnl(self, Vector2.ZERO, DESIGN, K.sb(Color("11152a"), 0))
	K.pnl(self, Vector2.ZERO, Vector2(w, 58), K.sb(Color("0c0f20"), 0))
	K.pnl(self, Vector2(456, 10), Vector2(230, 48), K.sb(Color("11152a"), 8))
	K.lbl(self, "order.js", Vector2(480, 18), 24, K.TEXT, K.mono)
	K.lbl(self, "menu.css", Vector2(716, 18), 24, K.DIM, K.mono)
	for i in 3:
		K.dot(
			self,
			Vector2(26 + i * 26, 29),
			7,
			[Color("ff6b6b"), Color("ffd166"), Color("7be08a")][i]
		)
	K.lbl(self, "shawarma-site", Vector2(116, 16), 24, K.DIM, K.monob)
	# left: the order's features
	K.pnl(self, Vector2(0, 58), Vector2(440, h - 98), K.sb(Color("0f1326"), 0))
	K.lbl(self, "ЗАКАЗ · ШАУРМА У АШОТА", Vector2(26, 80), 20, K.DIM, K.monob)
	var feats := [
		["Интерфейс", K.T_UI, 4, 5, false],
		["Логика", K.T_LOGIC, 2, 4, false],
		["Данные", K.T_DATA, 1, 3, true],
		["Сеть", K.T_NET, 0, 2, false],
	]
	for i in feats.size():
		var f: Array = feats[i]
		var y := 130.0 + i * 96.0
		K.dot(self, Vector2(36, y + 16), 8, f[1])
		K.lbl(self, f[0], Vector2(56, y), 27, K.TEXT, K.nun9)
		K.lbl(
			self,
			"%d/%d" % [f[2], f[3]],
			Vector2(300, y + 2),
			25,
			K.DIM,
			K.mono,
			110,
			HORIZONTAL_ALIGNMENT_RIGHT
		)
		K.pbar(self, Vector2(28, y + 46), Vector2(380, 14), float(f[2]) / float(f[3]), f[1])
		if f[4]:
			var q := K.pnl(
				self, Vector2(200, y), Vector2(40, 34), K.sb(Color(K.BUG, 0.2), 8, K.BUG, 2)
			)
			K.lbl(q, "?", Vector2(0, -1), 26, K.BUG, K.monob, 40, HORIZONTAL_ALIGNMENT_CENTER)
	K.lbl(self, "КАЧЕСТВО", Vector2(26, 530), 20, K.DIM, K.monob)
	K.stars(self, Vector2(28, 566), 3, 5, 16.0, K.WARM)
	K.lbl(self, "БАГИ", Vector2(26, 626), 20, K.DIM, K.monob)
	K.lbl(self, "найдено 1 · скрыто ?", Vector2(26, 652), 24, K.TEXT, K.mono)
	# code with the gutter; the last line is the one being typed
	var lines: Array = preload("res://ui/ide/sample_code.gd").LINES
	K.pnl(
		self,
		Vector2(440, Y0 + (lines.size() - 1) * LH - 4),
		Vector2(w - 440, LH),
		K.sb(Color(1, 1, 1, 0.045), 0)
	)
	for i in lines.size():
		K.lbl(
			self,
			str(i + 1),
			Vector2(452, Y0 + i * LH),
			24,
			Color("3c4470"),
			K.mono,
			50,
			HORIZONTAL_ALIGNMENT_RIGHT
		)
		var rt := RichTextLabel.new()
		rt.bbcode_enabled = true
		rt.text = lines[i]
		rt.fit_content = true
		rt.scroll_active = false
		rt.autowrap_mode = TextServer.AUTOWRAP_OFF
		rt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rt.position = Vector2(CODE_X, Y0 + i * LH)
		rt.size = Vector2(w - CODE_X - 10, LH)
		rt.add_theme_font_override("normal_font", K.mono)
		rt.add_theme_font_size_override("normal_font_size", 25)
		add_child(rt)
		_last = rt
	var cy := Y0 + (lines.size() - 1) * LH
	_cursor = K.pnl(self, Vector2(CODE_X, cy + 2), Vector2(3, 30), K.sb(Color("ece9f7"), 1))
	_popup = Control.new()
	_popup.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_popup.position = Vector2(CODE_X + 330, cy - (4 * 46 + 16) - 4)
	add_child(_popup)
	K.pnl(
		_popup,
		Vector2.ZERO,
		Vector2(470, 4 * 46 + 16),
		K.sb(Color("1b2045"), 10, Color("3a4378"), 2)
	)
	var items := [
		["Вёрстка", K.T_UI], ["Запрос к базе", K.T_DATA], ["Копипаста", K.T_LOGIC], ["Тест", K.T_QA]
	]
	for i in items.size():
		var it: Array = items[i]
		if i == 1:
			K.pnl(_popup, Vector2(6, 8 + i * 46), Vector2(458, 44), K.sb(Color(K.COLD, 0.16), 6))
		K.dot(_popup, Vector2(28, 30 + i * 46), 7, it[1])
		K.lbl(_popup, it[0], Vector2(48, 13 + i * 46), 25, K.TEXT, K.mono)
	K.pnl(self, Vector2(0, h - 40), Vector2(w, 40), K.sb(Color("0c0f20"), 0))
	_status = K.lbl(self, "", Vector2(20, h - 34), 20, K.DIM, K.mono)
	K.dot(self, Vector2(w - 200, h - 20), 6, Color("7be08a"))
	K.lbl(self, "Ашот онлайн", Vector2(w - 186, h - 34), 20, K.DIM, K.mono)
