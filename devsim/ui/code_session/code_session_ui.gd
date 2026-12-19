extends Control
## The code session screen (M01) over the seated view: the order with its features on the left,
## the editor, turn and intents on top, the hand of snippet cards below. It reads CodeSession,
## sends it the player's intents (play, end the hour, submit) and plays the returned events back.
## Every order opens with its offer; a tutorial order also runs the guide over the screen.

signal leave_requested
signal restart_requested
signal result_shown(result: Dictionary)
signal tutorial_finished(skipped: bool)
# what the player did, for the guide
signal offer_accepted
signal card_selected(id: String)
signal card_played(id: String, feature_id: String)
signal hour_ended(kept: bool)
signal submitted
signal idle

const K := preload("res://ui/ui_kit.gd")
const CardView := preload("res://ui/code_session/card_view.gd")
const FeatureRow := preload("res://ui/code_session/feature_row.gd")
const IdeView := preload("res://ui/code_session/ide_view.gd")
const ResultView := preload("res://ui/code_session/result_view.gd")
const Juice := preload("res://ui/code_session/juice.gd")
const SessionHud := preload("res://ui/code_session/session_hud.gd")
const OfferView := preload("res://ui/code_session/offer_view.gd")
const TutorialView := preload("res://ui/code_session/tutorial_view.gd")
const TUTORIAL := "res://content/tutorial.json"
const FRAME := Vector2(1600, 720)
const HAND := Rect2(420, 510, 984, 190)
const GAP := 14.0

static var _played_once := false
static var _kept_once := false

var session: CodeSession
var leave_text := "Встать"
var _frame: Control
var _rows: Array[FeatureRow] = []
var _cards: Array[CardView] = []
var _ide: IdeView
var _result: ResultView
var _sel := -1
var _target := -1
var _busy := false
var _hint: Label
var _hud: SessionHud
var _fx: Juice
var _stars: Control
var _piles: Label
var _junk: Label
var _build_b: Button
var _submit_b: Button
var _deck_pos := Vector2(200, 650)
var _pending: CodeSession  # a restart asked for mid-animation waits for the chain to end
var _offer: OfferView
var _guide: TutorialView


func _ready() -> void:
	K.fonts()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	resized.connect(_fit)


## Builds the screen for a fresh session and deals the first hour.
func begin(s: CodeSession) -> void:
	if _busy:
		_pending = s
		return
	session = s
	for c in get_children():
		c.free()
	_rows.clear()
	_cards.clear()
	_sel = -1
	_busy = false
	var dim := ColorRect.new()  # calms the room behind: the window's city lights fight the text
	dim.color = Color(0.043, 0.051, 0.133, 0.62)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(dim)
	_frame = Control.new()
	_frame.size = FRAME
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_frame)
	_build()
	_fit()
	_busy = true
	_offer = OfferView.new()
	_frame.add_child(_offer)
	_offer.open(session.order, session.features, FRAME)
	_offer.accepted.connect(_on_accept)
	_guide = null
	if session.order.get("tutorial", false):
		_guide = TutorialView.new()
		_frame.add_child(_guide)
		_guide.start(self, CodeSession.load_json(TUTORIAL), FRAME)
		_guide.finished.connect(tutorial_finished.emit, CONNECT_DEFERRED)


func _on_accept() -> void:
	_offer = null
	_busy = false
	offer_accepted.emit()
	_run(session.start())


func _fit() -> void:
	if not _frame:
		return
	var s := minf(size.x / FRAME.x, size.y / FRAME.y)
	_frame.scale = Vector2(s, s)
	_frame.position = (size - FRAME * s) * 0.5


# ------------------------------------------------------------------ layout
func _build() -> void:
	var o: Dictionary = session.order
	var solid := Color(K.BG, 0.95)
	var op := K.pnl(_frame, Vector2(20, 20), Vector2(384, 680), K.sb(solid, 22))
	K.lbl(op, "ЗАКАЗ · %s" % String(o["client"]).to_upper(), Vector2(24, 18), 16, K.COLD, K.nun9)
	K.lbl(op, o["title"], Vector2(24, 40), 26, K.TEXT, K.nun9)
	for k in session.features.size():
		var row: FeatureRow = FeatureRow.new()
		row.position = Vector2(16, 92 + k * 118)
		op.add_child(row)
		row.setup(session.features[k])
		row.tapped.connect(_on_row.bind(k))
		_rows.append(row)
	K.lbl(op, "ОЦЕНКА", Vector2(24, 560), 16, K.DIM, K.nun9)
	_stars = Control.new()
	_stars.position = Vector2(24, 584)
	op.add_child(_stars)
	_piles = K.lbl(op, "", Vector2(24, 618), 17, K.DIM, K.nun9)
	_junk = K.lbl(op, "", Vector2(24, 644), 17, K.BUG, K.nun9)
	_deck_pos = Vector2(80, 640)
	_hud = SessionHud.new()
	_frame.add_child(_hud)
	_hud.setup()
	var back := K.button(_frame, "‹  " + leave_text, Vector2(1436, 30), Vector2(144, 64), 20)
	back.pressed.connect(leave_requested.emit)
	_ide = IdeView.new()
	_ide.position = Vector2(420, 116)
	_frame.add_child(_ide)
	var f0: Dictionary = session.features[0]
	_ide.setup(
		1160,
		378,
		o["project"],
		[
			"// %s — %s" % [o["title"], o["client"]],
			(
				"// ТЗ: "
				+ ", ".join(
					session.features.map(
						func(f: Dictionary) -> String: return String(f["name"]).to_lower()
					)
				)
			),
			"",
			'import { api } from "./api.js"',
		]
	)
	_ide.set_file(f0["file"])
	_build_b = K.button(_frame, "Сборка ▶", Vector2(1420, 528), Vector2(160, 76), 23)
	_build_b.pressed.connect(_on_build)
	_submit_b = K.button(_frame, "Сдать ✓", Vector2(1420, 618), Vector2(160, 76), 23)
	_submit_b.pressed.connect(_on_submit)
	_hint = K.lbl(_frame, "", Vector2(HAND.position.x, HAND.position.y - 74), 18, K.TEXT, K.nun9)
	var pill := K.sb(Color(K.BG, 0.96), 16, K.MINT, 2)
	pill.content_margin_left = 18
	pill.content_margin_right = 18
	pill.content_margin_top = 6
	pill.content_margin_bottom = 6
	_hint.add_theme_stylebox_override("normal", pill)
	_result = ResultView.new()
	_result.visible = false
	_frame.add_child(_result)
	_result.again_pressed.connect(restart_requested.emit, CONNECT_DEFERRED)
	_result.leave_pressed.connect(leave_requested.emit)
	_fx = Juice.new()
	_fx.frame = _frame
	_frame.add_child(_fx)


# ------------------------------------------------------------------ state -> view
func _refresh() -> void:
	for k in _rows.size():
		_rows[k].set_state(session.features[k], false)
	for i in _cards.size():
		_cards[i].set_blocked(session.block_reason(i))
	_hud.refresh(session)
	for c in _stars.get_children():
		c.free()
	var pred := session.predicted_stars()
	for i in 5:
		Juice.star(_stars, Vector2(14 + i * 32, 12), 12.0, clampf(pred - i, 0.0, 1.0))
	if session.totals()["suspect"]:
		K.lbl(_stars, "?  возможны баги", Vector2(172, -2), 16, K.BUG, K.nun9)
	_piles.text = "колода %d · сброс %d" % [session.deck.size(), session.discard.size()]
	var junk := []
	if session.count_in_deck("debt") > 0:
		junk.append("техдолг ×%d" % session.count_in_deck("debt"))
	if session.count_in_deck("tired") > 0:
		junk.append("усталость ×%d" % session.count_in_deck("tired"))
	_junk.text = " · ".join(junk)
	var any_play := false
	for i in _cards.size():
		any_play = any_play or session.block_reason(i) == ""
	_style_button(_build_b, not any_play and not session.over)
	_style_button(_submit_b, session.can_submit())
	_submit_b.modulate.a = 1.0 if session.can_submit() else 0.45
	_layout_cards(false)
	_update_hint()


## One line over the hand that teaches the next move, until the player has made it once.
func _update_hint() -> void:
	var t := ""
	if session.over or _guide:
		t = ""
	elif _sel >= 0 and session.block_reason(_sel) != "":
		t = "Сейчас не сыграть · «Сборка ▶» — оставить её на следующий час (−1 фокус)"
	elif _sel >= 0 and not _kept_once:
		t = "Ещё тап — сыграть · «Сборка ▶» — оставить на следующий час (−1 фокус)"
	elif _sel < 0 and not _played_once:
		t = "Тап — выбрать карту · ещё тап — сыграть"
	_hint.text = t
	_hint.visible = t != ""
	_hint.size = Vector2.ZERO  # shrink to the new text, then center over the hand
	_hint.position.x = HAND.get_center().x - _hint.get_minimum_size().x * 0.5


func _style_button(b: Button, hot: bool) -> void:
	var r := 38.0
	var st := K.sb(K.MINT if hot else Color(K.MINT, 0.12), r, K.MINT, 0 if hot else 3)
	for s in ["normal", "hover", "focus"]:
		b.add_theme_stylebox_override(s, st)
	var fc := Color("10231c") if hot else K.MINT
	for c in ["font_color", "font_hover_color", "font_focus_color"]:
		b.add_theme_color_override(c, fc)


func _layout_cards(animate: bool) -> void:
	var n := _cards.size()
	if n == 0:
		return
	var w := _card_width()  # the hand stays compact and centered as it empties
	var x0 := HAND.position.x + (HAND.size.x - (w * n + GAP * (n - 1))) * 0.5
	for i in n:
		var c := _cards[i]
		var lift := session.tuning.lift_px if i == _sel else 0.0
		var p := Vector2(x0 + i * (w + GAP), HAND.position.y - lift)
		if animate:
			create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).tween_property(
				c, "position", p, 0.12
			)
		else:
			c.position = p


func _card_width() -> float:
	var n := maxi(1, session.tuning.hand_size)
	return minf(CardView.SIZE.x, (HAND.size.x - GAP * (n - 1)) / n)


# ------------------------------------------------------------------ input
func _on_card(card: CardView) -> void:
	var i := _cards.find(card)
	if _busy or session.over or i < 0:
		return
	var why := session.block_reason(i)
	if i == _sel and why == "":
		_play(i, _target)
		return
	if why != "":
		Sfx.play("focus", 0.6, -4.0)
		_fx.wobble(card)
		_fx.text(why, card.position + Vector2(card.size.x * 0.5 - 100, -30), K.TEXT, 20)
		if i != _sel and session.cost(i) >= 0 and not session.over:
			_select(i)  # still selectable: it can be kept for the next hour
		return
	_select(i)


func _on_row(k: int) -> void:
	if _busy or _sel < 0 or session.block_reason(_sel) != "":
		return
	if session.targets(_sel).has(k):
		_play(_sel, k)


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb and mb.pressed and _sel >= 0 and not _busy:
		_select(-1)


func _select(i: int) -> void:
	_sel = i
	for k in _cards.size():
		_cards[k].set_selected(k == i)
	for row in _rows:
		row.set_target(0)
	_target = -1
	if i >= 0:
		Sfx.play("deal", 1.4, -6.0)
		card_selected.emit(session.hand[i])
	if i >= 0 and session.block_reason(i) == "":
		_target = session.default_target(i)
		for k in session.targets(i):
			_rows[k].set_target(2 if k == _target else 1)
		if _target >= 0:
			_rows[_target].preview(session.points(i, _target))
			_ide.set_file(session.features[_target]["file"])
	_layout_cards(true)
	_update_hint()


func _play(i: int, k: int) -> void:
	_select_clear()
	_played_once = true
	_hint.visible = false
	var id := session.hand[i]
	var kk := k if k >= 0 else session.default_target(i)
	var ev := session.play(i, k)
	if not ev.is_empty():
		card_played.emit(id, session.features[kk]["id"] if kk >= 0 else "")
	_run(ev)


func _select_clear() -> void:
	_sel = -1
	for row in _rows:
		row.set_target(0)
	for c in _cards:
		c.set_selected(false)


func _on_build() -> void:
	if _busy or session.over:
		return
	var keep := _sel if _sel >= 0 and session.cost(_sel) >= 0 else -1
	_select_clear()
	_hint.visible = false
	hour_ended.emit(keep >= 0)
	_run(session.end_turn(keep))


func _on_submit() -> void:
	if _busy:
		return
	if not session.can_submit():
		Sfx.play("focus", 0.6, -4.0)
		_fx.text("Сначала доделай все фичи", Vector2(1180, 590), K.TEXT, 20)
		return
	_select_clear()
	submitted.emit()
	_run(session.submit())


# ------------------------------------------------------------------ event playback
func _run(events: Array[Dictionary]) -> void:
	_busy = true
	for e in events:
		await _show(e)
	_busy = false
	if _pending:
		var s := _pending
		_pending = null
		begin(s)
		return
	_refresh()
	idle.emit()


func _show(e: Dictionary) -> void:
	var t: CodeSessionTuning = session.tuning
	match e["type"]:
		"play":
			var c: CardView = _cards[e["slot"]]
			_cards.remove_at(e["slot"])
			Sfx.play("card")
			var to := _ide.position + Vector2(560, 160)
			var tw := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(
				Tween.EASE_IN
			)
			tw.tween_property(c, "position", to, t.card_fly_s)
			tw.tween_property(c, "scale", Vector2(0.5, 0.5), t.card_fly_s)
			tw.tween_property(c, "modulate:a", 0.0, t.card_fly_s)
			tw.chain().tween_callback(c.queue_free)
			_layout_cards(true)
			if int(e["feature"]) >= 0:
				_ide.set_file(session.features[e["feature"]]["file"])
			await tw.finished
		"focus":
			_hud.pips(session)
			if e.has("gain") and int(e["gain"]) > 0:
				Sfx.play("focus", 1.2)
				_fx.text("+%d фокуса" % e["gain"], Vector2(520, 90), K.WARM, 22)
			elif e.has("gain"):
				Sfx.play("junk", 0.8)
				_fx.text("Усталость: −%d фокус" % -int(e["gain"]), Vector2(520, 90), K.BUG, 22)
				await _wait(0.3)
		"code":
			_ide.cps = t.type_chars_per_sec
			_ide.type_lines(e["lines"], e["tone"])
		"progress":
			var row := _rows[e["feature"]]
			var gain := int(e["to"]) - int(e["from"])
			row.preview(0)
			row.animate_progress(e["from"], e["to"], t.bar_fill_s)
			Sfx.play("tick", 1.0 + gain * 0.08)
			_fx.text("+%d" % gain, _row_pos(e["feature"]) + Vector2(300, 30), row.color, 26)
			await _wait(t.bar_fill_s * 0.7)
			if e["done"]:
				row.punch(1.15)
				_fx.burst(_row_pos(e["feature"]) + Vector2(176, 58), row.color)
				Sfx.play("done")
				_fx.text("Готово!", _row_pos(e["feature"]) + Vector2(120, 10), K.MINT, 24)
				await _wait(0.2)
		"suspect":
			var row := _rows[e["feature"]]
			row.set_state(session.features[e["feature"]], false)
			row.pop("suspect")
			Sfx.play("risk")
			if e.get("by", "") == "debt":
				_fx.text(
					"Техдолг аукнулся «?»", _row_pos(e["feature"]) + Vector2(80, 70), K.BUG, 20
				)
			await _wait(0.15)
		"reveal":
			var row := _rows[e["feature"]]
			row.set_state(session.features[e["feature"]], false)
			if int(e["count"]) > 0:
				row.pop("bugs")
				row.punch(1.08)
				_ide.bug_crawl()
				Sfx.play("bug")
				_fx.shake(t.shake_px)
				_fx.text(
					"Баг! ×%d" % e["count"], _row_pos(e["feature"]) + Vector2(140, 66), K.BUG, 24
				)
			else:
				Sfx.play("clean")
				_fx.text("Чисто ✓", _row_pos(e["feature"]) + Vector2(140, 66), K.MINT, 24)
			await _wait(0.35)
		"fix":
			var row := _rows[e["feature"]]
			row.set_state(session.features[e["feature"]], false)
			if int(e["count"]) > 0:
				Sfx.play("fix")
				_fx.text(
					"−%d баг" % e["count"], _row_pos(e["feature"]) + Vector2(140, 66), K.MINT, 24
				)
				row.punch(1.06)
			await _wait(0.25)
		"add_card":
			var def: Dictionary = session.cards[e["card"]]
			Sfx.play("junk")
			_fx.fly("+ " + String(def["name"]), _ide.position + Vector2(500, 200), _deck_pos, K.BUG)
			await _wait(0.3)
		"exhaust":
			Sfx.play("fix", 0.8)
			_fx.text("Техдолг разобран", Vector2(760, 470), K.MINT, 22)
		"draw":
			await _deal(e["cards"])
		"discard":
			Sfx.play("card", 0.8, -4.0)
			var kept: CardView = null
			if int(e["keep"]) >= 0:
				kept = _cards[e["keep"]]
				_kept_once = true
			for c in _cards:
				if c == kept:
					continue
				var tw := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC)
				tw.tween_property(c, "position", _deck_pos - c.size * 0.25, 0.2)
				tw.tween_property(c, "scale", Vector2(0.5, 0.5), 0.2)
				tw.tween_property(c, "modulate:a", 0.0, 0.2)
				tw.chain().tween_callback(c.queue_free)
			_cards.clear()
			if kept:
				_cards.append(kept)
				kept.set_prepared(session.cost(0))
				kept.set_blocked(session.block_reason(0))
				Sfx.play("focus", 1.4, -2.0)
				_layout_cards(true)
			await _wait(0.2)
		"build":
			_ide.status("Сборка…", K.DIM)
			await _wait(0.35)
			var crashed: Array = e["crashed"]
			if crashed.is_empty():
				Sfx.play("build")
				_ide.status("Сборка прошла ✓", K.MINT)
			else:
				Sfx.play("crash")
				_fx.shake(t.shake_px * 1.5)
				var names: Array = crashed.map(
					func(c: Dictionary) -> String: return session.features[c["feature"]]["name"]
				)
				_ide.status("Сборка упала: баг в «%s»" % ", ".join(names), K.BUG)
				for c: Dictionary in crashed:
					_rows[c["feature"]].set_state(session.features[c["feature"]], false)
					_rows[c["feature"]].pop("bugs")
				_ide.bug_crawl()
				await _wait(0.35)
		"turn":
			_hud.tick(session)
		"intent":
			var it: Dictionary = e["intent"]
			Sfx.play("ping")
			var mom: bool = it["kind"] == "focus"
			var who := "Мама" if mom else String(session.order["client"])
			_fx.bubble(who, it["say"], K.WARM if mom else K.T_NET)
			for k in _rows.size():
				_rows[k].set_state(session.features[k], true)
			await _wait(0.6)
		"piles":
			pass
		"result":
			_result.visible = true
			_result.show_result(e, session.order["client"], FRAME, leave_text, _guide == null)
			Metrics.events.append("order_submitted_%s" % e["stars"])
			Metrics.completed = true
			var before := Profile.money
			result_shown.emit(e)  # the room credits the pay
			get_tree().create_timer(1.9, false).timeout.connect(
				_hud.pay_in.bind(_result.money_point(), before, Profile.money)
			)


func _deal(ids: Array) -> void:
	var w := _card_width()
	for id: String in ids:
		var c: CardView = CardView.new()
		_frame.add_child(c)
		_frame.move_child(c, _result.get_index())
		c.setup(id, session.cards[id], _effect_text(id), w)
		c.tapped.connect(_on_card.bind(c))
		c.position = _deck_pos - c.size * 0.5
		c.scale = Vector2(0.4, 0.4)
		_cards.append(c)
		c.set_blocked(session.block_reason(_cards.size() - 1))
		create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(
			c, "scale", Vector2.ONE, 0.22
		)
		_layout_cards(true)
		Sfx.play("deal", randf_range(0.9, 1.1))
		await _wait(0.06)
	await _wait(0.1)


func _effect_text(id: String) -> String:
	var c: Dictionary = session.cards[id]
	if c.has("points"):
		if c["target"] == "any":
			return "+%d в любую фичу" % c["points"]
		for f in session.features:
			if f["type"] == c["type"]:
				return "+%d %s" % [c["points"], f["into"]]
	return c["text"]


# ------------------------------------------------------------------ spots for the guide
## Where a named part of the screen is, in frame coordinates ("card:<id>", "row:<feature id>",
## "offer:…", "result:…", or a panel name).
func rect_of(target: String) -> Rect2:
	var r := Rect2()
	if target.begins_with("offer:") and _offer:
		r = _offer.rect_of(target)
	elif target.begins_with("result:"):
		r = _result.rect_of(target)
	elif target.begins_with("card:"):
		for i in _cards.size():
			if _cards[i].id == target.substr(5):
				r = _card_rect(i)
				break
	elif target.begins_with("row:"):
		for k in session.features.size():
			if session.features[k]["id"] == target.substr(4):
				r = Rect2(_row_pos(k), FeatureRow.SIZE)
	else:
		var by_name := {
			"order": Rect2(20, 20, 384, 680),
			"turn": Rect2(420, 20, 296, 84),
			"intents": Rect2(728, 20, 500, 84),
			"wallet": _hud.wallet_rect(),
			"ide": Rect2(_ide.position, Vector2(1160, 378)),
			"hand": HAND,
			"build": Rect2(_build_b.position, _build_b.size),
			"submit": Rect2(_submit_b.position, _submit_b.size),
			"stars": Rect2(30, 566, 364, 74),
		}
		r = by_name.get(target, Rect2())
	return r


## A card's resting place (where the layout tween ends), lifted when selected.
func _card_rect(i: int) -> Rect2:
	var n := _cards.size()
	var w := _card_width()
	var x0 := HAND.position.x + (HAND.size.x - (w * n + GAP * (n - 1))) * 0.5
	var lift := session.tuning.lift_px if i == _sel else 0.0
	return Rect2(Vector2(x0 + i * (w + GAP), HAND.position.y - lift), Vector2(w, CardView.SIZE.y))


# ------------------------------------------------------------------ juice
func _row_pos(k: int) -> Vector2:
	return Vector2(20, 20) + _rows[k].position


func _wait(s: float) -> void:
	await get_tree().create_timer(s, false).timeout
