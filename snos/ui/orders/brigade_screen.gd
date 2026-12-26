class_name BrigadeScreen
extends Screen
## The brigade: its orders on a plan of the place, the chosen one told about at the right, the
## money and the way to the shop.

signal asked(what: StringName)

const CARD := 460.0
const PAD := 22.0
const SHOP := Vector2(330, 88)
## A picture of the place only where the card has so much room left: not on a phone.
const PICTURE := 170.0
## Seconds after a purchase in which the way to work, which now stands there, does not answer: the
## second tap of a quick two was not meant for it.
const SECOND_TAP := 0.4

## After the bill: the way back is the menu then, not the site.
var leads_home := false

var _plan := OrderPlan.new()
var _card := PanelContainer.new()
var _purse := Purse.new()
var _note: Label
var _shop: Button
var _shop_says := Look.label("", &"Small")
var _go: Button
var _just_bought := false


func _init() -> void:
	super()
	name = "Brigade"


func _build() -> void:
	var rows := column(22.0)
	page.add_child(rows)
	var head := header("Бригада", " ")
	_note = head.get_child(1).get_child(0)
	head.add_child(_purse)
	rows.add_child(head)
	var line := row(24.0)
	line.size_flags_vertical = SIZE_EXPAND_FILL
	rows.add_child(line)
	_plan.size_flags_horizontal = SIZE_EXPAND_FILL
	line.add_child(_plan)
	_card.custom_minimum_size.x = CARD
	_card.clip_contents = true
	var skin := Look.plate(Look.PLATE, Look.HAIRLINE, 2, 33)
	skin.set_content_margin_all(PAD)
	skin.content_margin_top = 16
	_card.add_theme_stylebox_override("panel", skin)
	line.add_child(_card)
	_plan.add_child(_shop_button())
	_plan.chosen_one.connect(_tell)
	_plan.entered.connect(func() -> void: (_go if _go else _shop).grab_focus())
	var next := Career.next()
	_plan.choose(next if next else Career.orders()[-1])


func chosen() -> Order:
	return _plan.chosen


func first() -> Control:
	return _go if _go else _plan.pin_of(chosen())


func turn_back() -> bool:
	if leads_home:
		asked.emit(&"menu")
	return leads_home


func refresh() -> void:
	var extra := Advice.bonuses()
	var done := [Career.done_count(), Career.orders().size(), extra.x, extra.y]
	_note.text = "ЛИПОВКА · СДАНО %d ИЗ %d · ПРЕМИЙ %d ИЗ %d" % done
	_purse.refresh()
	_plan.refresh()
	_tell(chosen())
	_tell_shop()


## In the corner of the plan; says what the money is good for.
func _shop_button() -> Button:
	_shop = button("", asked.emit.bind(&"shop"))
	_shop.name = "Shop"
	_shop.set_anchors_and_offsets_preset(PRESET_BOTTOM_LEFT)
	_shop.offset_top = -SHOP.y
	_shop.offset_right = SHOP.x
	var words := column(-6.0)
	words.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	words.offset_left = 78
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	var title := Look.label("МАГАЗИН", &"Figure")
	title.add_theme_font_size_override("font_size", 40)
	words.add_child(title)
	_shop_says.add_theme_font_size_override("font_size", 22)
	words.add_child(_shop_says)
	_shop.add_child(words)
	var icon := TextureRect.new()
	icon.texture = load("res://ui/icons/shop.svg")
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.position = Vector2(22, 24)
	icon.size = Vector2(40, 40)
	icon.mouse_filter = MOUSE_FILTER_IGNORE
	_shop.add_child(icon)
	return _shop


func _tell_shop() -> void:
	var wanted := Advice.wanted()
	if wanted == &"":
		_shop_says.text = "Всё куплено"
		Look.tint(_shop_says, Look.DUST)
		return
	var title: String = ToolCards.of(wanted).title
	if Career.can_buy(wanted):
		_shop_says.text = "Хватает на " + ToolCards.of(wanted).buy
	else:
		_shop_says.text = "%s, %s" % [title, Money.text(Career.PRICES[wanted])]
	Look.tint(_shop_says, Look.ORANGE if Career.can_buy(wanted) else Look.DUST)
	_shop.offset_right = maxf(SHOP.x, _shop_says.get_combined_minimum_size().x + 78.0 + PAD)


func _tell(order: Order) -> void:
	if not is_node_ready():
		return
	for old in _card.get_children():
		_card.remove_child(old)
		old.queue_free()
	_go = null
	var rows := column(8.0)
	_card.add_child(rows)
	rows.add_child(_heading(order))
	var task := Look.label(order.task, &"Small")
	Look.tint(task, Look.BONE if Career.is_open(order) else Look.DUST)
	task.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	task.custom_minimum_size = Vector2(CARD - 2.0 * PAD, 0)
	rows.add_child(task)
	rows.add_child(_pays(order))
	rows.add_child(_place(order))
	if Career.is_open(order):
		rows.add_child(_advice(order))
		_go = _way_in(order)
		rows.add_child(_go)
	else:
		var why := Look.label(_opens_when(order), &"Small")
		why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		why.custom_minimum_size = Vector2(CARD - 2.0 * PAD, 100)
		why.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		rows.add_child(why)
	# A gamepad comes back to the same number: any other would become the chosen one.
	for made: Button in rows.find_children("*", "Button", true, false):
		made.focus_neighbor_left = made.get_path_to(_plan.pin_of(order))
	rows.modulate.a = 0.0
	Look.motion(rows).tween_property(rows, "modulate:a", 1.0, Look.FAST)


## What is left between the sums and the button.
func _place(order: Order) -> Control:
	var room := spring()
	room.resized.connect(
		func() -> void:
			if room.size.y < PICTURE or room.get_child_count() > 0:
				return
			var shown := TextureRect.new()
			shown.texture = order.picture()
			shown.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			shown.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			shown.mouse_filter = MOUSE_FILTER_IGNORE
			shown.modulate = Color.WHITE if Career.is_open(order) else Color(1, 1, 1, 0.4)
			room.add_child(shown)
			shown.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 6)
	)
	return room


static func _opens_when(order: Order) -> String:
	if order.after:
		return "Откроется после наряда № %d" % Career.find(order.after).number
	var left_to_do := Career.orders_before(order)
	if left_to_do == 1:
		return "Откроется, когда сдадите ещё один наряд"
	var word := "наряда" if left_to_do < 5 else "нарядов"
	return "Сдайте ещё %d %s, и он откроется" % [left_to_do, word]


func _heading(order: Order) -> Control:
	var words := column(-8.0)
	var state := "ПОКА ЗАКРЫТ"
	if Career.is_done(order):
		state = "СДАН"
	elif Career.is_open(order):
		state = "ОТКРЫТ"
	words.add_child(Look.label("НАРЯД № %d · %s" % [order.number, state], &"Note"))
	var title := Look.label(order.title.to_upper(), &"Name")
	var room := CARD - 2.0 * PAD
	var wide := Look.HEAD.get_string_size(title.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 54).x
	if wide > room:
		title.add_theme_font_size_override("font_size", floori(54.0 * room / wide))
	words.add_child(title)
	return words


func _pays(order: Order) -> Control:
	var list := column(0.0)
	list.add_child(HSeparator.new())
	if order.each:
		var left_over := order.bonuses.size()
		for i in order.bonuses.size():
			left_over -= int(Career.has_bonus(order, i))
		list.add_child(_pay_line("За каждый дом", order.each, left_over == 0, true))
		var said := "%d из %d" % [left_over, order.bonuses.size()]
		list.add_child(TickRow.new("Ещё стоят", said, TickRow.Mark.OPEN, true))
		list.add_child(HSeparator.new())
		return list
	list.add_child(_pay_line("Оплата", order.pay, Career.is_done(order), true))
	for i in order.bonuses.size():
		var bonus := order.bonuses[i]
		list.add_child(_pay_line(bonus.text, bonus.pay, Career.has_bonus(order, i), false))
	list.add_child(HSeparator.new())
	return list


static func _pay_line(what: String, sum: int, had: bool, strong: bool) -> TickRow:
	if had:
		return TickRow.new(what, "получено", TickRow.Mark.PAID)
	var said := Money.text(sum) if strong else Money.plus(sum)
	return TickRow.new(what, said, TickRow.Mark.OPEN, strong)


## Which tool it is made for, and whether that is there; a button if there is money for it.
func _advice(order: Order) -> Control:
	if Career.can_buy(order.tool) and not order.must:
		var made := _purchase(order, &"")
		made.custom_minimum_size.y = 72
		return made
	var line := row(10.0)
	line.custom_minimum_size.y = 34
	var tool := ToolCards.of(order.tool)
	var have := Career.owns(order.tool)
	var needed := order.must and not have
	var icon := TextureRect.new()
	icon.texture = ToolCards.icon(tool)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(30, 30)
	icon.modulate = Look.ORANGE if needed else Look.DUST
	line.add_child(icon)
	var words := Look.label("", &"Small")
	words.size_flags_horizontal = SIZE_EXPAND_FILL
	words.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	var price := Money.text(Career.PRICES[order.tool])
	if have:
		words.text = "%s при вас" % tool.title
	elif needed:
		words.text = "Нужно купить %s, %s" % [tool.buy, price]
		Look.tint(words, Look.ORANGE)
	else:
		words.text = "Советуем %s, %s" % [tool.buy, price]
	line.add_child(words)
	return line


## Buys the tool of the order without going to the shop.
func _purchase(order: Order, kind: StringName) -> Button:
	var price := Money.text(Career.PRICES[order.tool])
	var words := "Купить %s  %s" % [ToolCards.of(order.tool).buy, price]
	var made := button(words, _buy.bind(order), kind, String(order.tool))
	made.name = "Buy"
	made.add_theme_font_size_override("font_size", 32)
	return made


func _buy(order: Order) -> void:
	if Career.buy(order.tool):
		Feel.play(self, &"bought")
		Settings.buzz(90, 0.9)
		refresh()
		_go.grab_focus(not Feel.by_pad)
		_just_bought = true
		await get_tree().create_timer(SECOND_TAP).timeout
		_just_bought = false


func _to_work() -> void:
	if not _just_bought:
		asked.emit(&"order")


func _way_in(order: Order) -> Button:
	var made: Button
	if order.must and Career.can_buy(order.tool):
		made = _purchase(order, &"Primary")
		made.add_theme_font_size_override("font_size", 38)
		made.custom_minimum_size.y = 100
		return made
	if order.must and not Career.owns(order.tool):
		made = button("В магазин", asked.emit.bind(&"shop"), &"Primary", "shop")
	elif Career.is_done(order):
		made = button("Ещё раз", _to_work, &"", "reset")
	else:
		made = button("За работу", _to_work, &"Primary", "hammer")
	made.name = "Go"
	made.custom_minimum_size.y = 100
	return made
