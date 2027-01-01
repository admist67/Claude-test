class_name BillScreen
extends Screen
## The work is handed over: line by line what it brings in. It is paid already when this opens.

signal asked(what: StringName)

const WIDE := 604.0
const LINE_TIME := 0.26
const COUNT_TIME := 0.8
const COIN := 0.075

var _bill: Career.Bill
## What the way on leads to.
var _then := &""
var _counting: Tween
var _now := Look.label("", &"Small")
var _next: Button
var _total := Look.label("", &"Title")
var _lines: Array[Control] = []
var _coined := 0
var _stamp := Stamp.new()


func _init(bill: Career.Bill, then := &"brigade") -> void:
	super()
	_bill = bill
	_then = then
	name = "Bill"
	cover = 0.35


func _build() -> void:
	var plate := Panel.new()
	plate.add_theme_stylebox_override(
		"panel", Look.plate(Color(Look.INK, 0.92), Look.HAIRLINE, 0, 48)
	)
	plate.set_anchors_preset(PRESET_LEFT_WIDE)
	plate.offset_left = -BEYOND
	add_child(plate)
	move_child(page, -1)
	var side := Look.SIDE + Look.side_of(get_viewport())
	plate.offset_right = WIDE + Look.SIDE + side
	var rows := column(12.0)
	rows.custom_minimum_size.x = WIDE
	rows.size_flags_horizontal = SIZE_SHRINK_BEGIN
	page.add_child(rows)
	var words := column(-10.0)
	var title := _bill.order.title.to_upper()
	words.add_child(Look.label("%s · %s" % [_bill.order.heading(), title], &"Note"))
	words.add_child(Look.label("РАСЧЁТ", &"Title"))
	rows.add_child(words)
	rows.add_child(_list())
	rows.add_child(_sum())
	_now.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_now.custom_minimum_size.x = WIDE
	rows.add_child(_now)
	rows.add_child(spring())
	rows.add_child(_ways())
	_stamp.position = Vector2(side + WIDE - Stamp.BOX.x - 10.0, Look.EDGE + 10.0)
	add_child(_stamp)
	_count_up()


func first() -> Control:
	return _next


## It cannot be taken back: the way back leads on, too.
func turn_back() -> bool:
	_go_on()
	return true


## The first touch ends the counting, the next one goes on.
func _go_on() -> void:
	if _counting and _counting.is_running():
		_counting.kill()
		for line in _lines:
			line.modulate.a = 1.0
		_total.text = Money.text(_bill.total())
		_come_down()
	else:
		asked.emit(_then)


func _list() -> Control:
	var order := _bill.order
	var list := column(0.0)
	list.add_child(HSeparator.new())
	_add_main(list)
	for i in 0 if order.each else order.bonuses.size():
		var mark := TickRow.Mark.DONE
		if _bill.had[i]:
			mark = TickRow.Mark.PAID
		elif not _bill.met[i]:
			mark = TickRow.Mark.MISSED
		_add(list, order.bonuses[i].text, _bill.bonuses[i], mark, false)
	_add(list, "Лом, %s" % Money.tonnes(_bill.tonnes), _bill.scrap, TickRow.Mark.DONE, false)
	list.add_child(HSeparator.new())
	return list


func _add_main(list: Control) -> void:
	var order := _bill.order
	var words: String = order.goal.text
	var sum := _bill.pay
	if order.each:
		sum = _bill.total() - _bill.scrap
		words = "Снесено: %d" % maxi(_bill.things, sum / order.each)
	elif _bill.chain:
		words = "Частей с одного удара: %s" % Money.number(_bill.chain)
	_add(list, words, sum, TickRow.Mark.DONE if sum else TickRow.Mark.PAID, true)


func _add(list: Control, what: String, sum: int, mark: TickRow.Mark, strong: bool) -> void:
	var said := Money.text(sum) if strong else Money.plus(sum)
	if mark == TickRow.Mark.PAID:
		said = "уже получено"
	elif mark == TickRow.Mark.MISSED:
		said = "в другой раз"
	var line := TickRow.new(what, said, mark, strong, 48.0)
	line.modulate.a = 0.0
	list.add_child(line)
	_lines.append(line)


func _sum() -> Control:
	var line := row()
	var words := Look.label("ИТОГО", &"Name")
	words.size_flags_horizontal = SIZE_EXPAND_FILL
	words.size_flags_vertical = SIZE_SHRINK_CENTER
	line.add_child(words)
	Look.tint(_total, Look.ORANGE)
	_total.text = Money.text(0)
	line.add_child(_total)
	return line


## How much there is now and what it is good for.
func refresh() -> void:
	var words := "В кассе %s." % Money.text(Career.money())
	var wanted := Advice.wanted()
	var mod := Advice.wanted_mod()
	var extra := Advice.bonuses()
	if _bill.order.side or Career.next() == null and Career.can_buy(mod):
		if Career.can_buy(wanted):
			words += " Хватает на %s." % ToolCards.of(wanted).buy
		elif Career.can_buy(mod):
			words += " Хватает на доработку «%s»." % Mods.of(mod).title
	elif _is_new() and _news():
		words = _news()
	elif Career.done().size() == SideJobs.AFTER and SideJobs.done() == 0:
		words += " Соседние сёла прослышали о вас: загляните в «Подработку»."
	elif Career.next() == null and extra.x >= extra.y:
		words = "Все наряды сданы. Все премии ваши."
	elif Career.next() == null:
		words = "Все наряды сданы. Недостающие премии можно добрать в любой день."
	elif Career.can_buy(wanted):
		words += " Хватает на %s." % ToolCards.of(wanted).buy
	elif _is_new():
		words += " На базе прибавилось: «%s»." % _trophy()
	_now.text = words


## The order is done with this bill and was not before.
func _is_new() -> bool:
	return _bill.pay > 0 and Career.is_done(_bill.order)


func _trophy() -> String:
	return Trophies.from(_bill.order).title


## What only the big ones bring: a part of the excavator, another place.
func _news() -> String:
	var words := ""
	var part := Digger.part_from(_bill.order)
	if part:
		words = "На базе прибавилось: «%s» и часть экскаватора, " % _trophy()
		words += part.title.to_lower() + "."
		if Digger.is_whole():
			words += " Он собран."
		elif part.id == &"track":
			words += " Он поедет с вами на следующий наряд."
	var place := Advice.opened_by(_bill.order)
	if place:
		words += " Открыто новое место: %s." % place.title.to_lower()
	return words


func _ways() -> Control:
	var line := row(12.0)
	_next = button("Дальше", _go_on, &"Primary", "play")
	_next.name = "Next"
	_next.custom_minimum_size.y = 112
	_next.size_flags_horizontal = SIZE_EXPAND_FILL
	line.add_child(_next)
	if _bill.order.side:  # that request is gone from the board
		return line
	var again := button("Ещё раз", asked.emit.bind(&"restart"), &"", "reset")
	again.name = "Restart"
	again.custom_minimum_size = Vector2(230, 112)
	line.add_child(again)
	return line


## One line after the other, then the sum runs up to its end and the stamp comes down.
func _count_up() -> void:
	_counting = Look.motion(self)
	var motion := _counting
	motion.tween_interval(0.35)
	for line in _lines:
		motion.tween_callback(Feel.play.bind(self, &"tick"))
		motion.tween_property(line, "modulate:a", 1.0, LINE_TIME)
	motion.tween_method(_show_sum, 0.0, float(_bill.total()), COUNT_TIME)
	motion.tween_callback(_come_down)


func _come_down() -> void:
	Feel.play(self, &"stamp")
	Settings.buzz(60, 0.9)
	_stamp.come_down()


func _show_sum(sum: float) -> void:
	_total.text = Money.text(roundi(sum))
	var now := Time.get_ticks_msec()
	if sum > 0.0 and now - _coined > COIN * 1000.0:
		_coined = now
		Feel.play(self, &"coin")


class Stamp:
	extends Control
	const BOX := Vector2(256, 72)

	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
		size = BOX
		pivot_offset = BOX * 0.5
		rotation = deg_to_rad(-7.0)
		modulate.a = 0.0

	func come_down() -> void:
		scale = Vector2.ONE * 1.7
		var motion := Look.motion(self).set_parallel()
		motion.tween_property(self, "scale", Vector2.ONE, 0.13).set_ease(Tween.EASE_IN)
		motion.tween_property(self, "modulate:a", 0.95, 0.08)

	func _draw() -> void:
		var box := Rect2(Vector2.ZERO, BOX)
		draw_rect(box, Look.ORANGE, false, 4.0)
		draw_rect(box.grow(-7.0), Color(Look.ORANGE, 0.7), false, 1.5)
		var at := Vector2(0, 54)
		draw_string(Look.HEAD, at, "ПРИНЯТО", HORIZONTAL_ALIGNMENT_CENTER, BOX.x, 52, Look.ORANGE)
