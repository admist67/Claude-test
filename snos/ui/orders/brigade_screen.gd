class_name BrigadeScreen
extends Screen
## The brigade: its orders on a plan of each place, the chosen one told about at the right, the
## money and the way to the shop. The last list has the work beside the orders, see SideJobs.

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
## The place whose orders are shown; null for the work beside them.
var _place: District
var _tabs: Array[Button] = []


## `beside` begins with the other list; so it does when all orders are done. Else it is the place of
## the next order, or `where`.
func _init(beside := false, where: District = null) -> void:
	super()
	name = "Brigade"
	if not beside and (where or Career.next()):
		_place = where if where else District.now()


func _build() -> void:
	var rows := column(22.0)
	page.add_child(rows)
	var head := header("Бригада", " ")
	_note = head.get_child(1).get_child(0)
	head.add_child(_lists())
	var back: Control = head.get_child(0)
	back.focus_neighbor_right = back.get_path_to(_tabs[0])
	_tabs[0].focus_neighbor_left = _tabs[0].get_path_to(back)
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
	_show_list(_place)


## A tab for every place and one for the work beside, one of them pressed.
func _lists() -> Control:
	var line := row(0.0)
	line.size_flags_vertical = SIZE_SHRINK_CENTER
	for place in District.all():
		_add_tab(line, place.title, String(place.map), _show_list.bind(place), place.is_open())
	_add_tab(line, "Подработка", "Beside", _show_list.bind(null), SideJobs.is_open())
	for i in range(1, _tabs.size()):
		side_by_side(_tabs[i - 1], _tabs[i])
	return line


## With a lock while nothing there can be begun.
func _add_tab(line: Control, title: String, called: String, does: Callable, open: bool) -> void:
	var made := button(title, does, &"", "" if open else "lock")
	made.name = called.to_pascal_case()
	made.toggle_mode = true
	made.add_theme_font_size_override("font_size", 32)
	_tabs.append(made)
	line.add_child(made)


## `place` is null for the work beside the orders.
func _show_list(place: District) -> void:
	_place = place
	var which := District.all().find(place) if place else _tabs.size() - 1
	for i in _tabs.size():
		_tabs[i].set_pressed_no_signal(i == which)
	if place:
		_plan.show_orders(place.orders, place)
		_plan.choose(_first_of(place))
		_tell_note()
		return
	var list: Array[Order] = []
	if SideJobs.is_open():
		list = SideJobs.board()
	_plan.show_orders(list, District.of(VillageOrders.MAP))
	if list:
		_plan.choose(list[0])
	else:
		_tell(null)
	_tell_note()


## The one to do there next.
static func _first_of(place: District) -> Order:
	var next := Career.next()
	if next and next in place.orders:
		return next
	for order in place.orders:
		if not Career.is_done(order):
			return order
	return place.orders[-1]


func chosen() -> Order:
	return _plan.chosen


func first() -> Control:
	if _go:
		return _go
	return _plan.pin_of(chosen()) if chosen() else _tabs[0]


func turn_back() -> bool:
	if leads_home:
		asked.emit(&"base")
	return leads_home


func refresh() -> void:
	_tell_note()
	_purse.refresh()
	_plan.refresh()
	_tell(chosen())
	_tell_shop()


func _tell_note() -> void:
	if _place == null:
		_note.text = "СДЕЛАНО ЗАЯВОК: %d" % SideJobs.done()
		return
	var extra := _place.bonuses()
	var done := [_place.done_count(), _place.orders.size(), extra.x, extra.y]
	_note.text = "СДАНО %d ИЗ %d · ПРЕМИЙ %d ИЗ %d" % done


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
	var mod := Mods.of(Advice.wanted_mod())
	var can := true
	if wanted and Career.can_buy(wanted):
		_shop_says.text = "Хватает на " + ToolCards.of(wanted).buy
	elif mod and Career.can_buy(mod.id):
		_shop_says.text = "Доработка: " + mod.title
	else:
		can = false
		_shop_says.text = "Всё куплено"
		if wanted:
			var price := Money.text(Career.PRICES[wanted])
			_shop_says.text = "%s, %s" % [ToolCards.of(wanted).title, price]
		elif mod:
			_shop_says.text = "%s, %s" % [mod.title, Money.text(mod.price)]
	Look.tint(_shop_says, Look.ORANGE if can else Look.DUST)
	_shop.offset_right = maxf(SHOP.x, _shop_says.get_combined_minimum_size().x + 78.0 + PAD)


func _tell(order: Order) -> void:
	if not is_node_ready():
		return
	for old in _card.get_children():
		_card.remove_child(old)
		old.queue_free()
	_go = null
	for tab in _tabs:
		tab.focus_neighbor_bottom = NodePath()
	var rows := column(8.0)
	_card.add_child(rows)
	if order == null:
		_tell_closed(rows)
		return
	rows.add_child(_heading(order))
	rows.add_child(_paragraph(order.task, Look.BONE if Career.is_open(order) else Look.DUST))
	rows.add_child(_pays(order))
	if order.side:
		rows.add_child(_paragraph("Погода: %s." % SideJobs.WEATHER[order.look], Look.DUST))
	if Career.is_open(order) and Finds.behind(order):
		rows.add_theme_constant_override("separation", 3)  # a phone has no line to spare
		rows.add_child(_rumour(order))
	rows.add_child(_view_of(order))
	if Career.is_open(order):
		rows.add_child(_advice(order))
		_go = _way_in(order)
		rows.add_child(_go if order.side == "" else _with_another(order))
	else:
		var why := Look.label(_opens_when(order), &"Small")
		why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		why.custom_minimum_size = Vector2(CARD - 2.0 * PAD, 100)
		why.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		rows.add_child(why)
	# A gamepad comes back to the same number: any other would become the chosen one.
	for made: Button in rows.find_children("*", "Button", true, false):
		if made.name != &"Another":
			made.focus_neighbor_left = made.get_path_to(_plan.pin_of(order))
		if made == _go:
			for tab in _tabs:
				tab.focus_neighbor_bottom = tab.get_path_to(made)
	rows.modulate.a = 0.0
	Look.motion(rows).tween_property(rows, "modulate:a", 1.0, Look.FAST)


## Why there is no work beside the orders yet.
func _tell_closed(rows: VBoxContainer) -> void:
	rows.add_child(Look.label("ПОДРАБОТКА", &"Name"))
	var words := "Соседние сёла тоже хотят что-нибудь снести. "
	words += "Заявки не кончаются, и платят за каждую."
	rows.add_child(_paragraph(words, Look.BONE))
	rows.add_child(spring())
	var left_to_do := SideJobs.AFTER - Career.done().size()
	var before := "Сдайте ещё %d наряда, и соседи позвонят." % left_to_do
	if left_to_do == 1:
		before = "Сдайте ещё один наряд, и соседи позвонят."
	rows.add_child(_paragraph(before, Look.ORANGE))


func _paragraph(text: String, color: Color) -> Label:
	var made := Look.label(text, &"Small")
	Look.tint(made, color)
	made.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	made.custom_minimum_size = Vector2(CARD - 2.0 * PAD, 0)
	return made


## The way to work, and beside it one to another request of that size.
func _with_another(order: Order) -> Control:
	if Game.order and order.id == Game.order.id:  # being worked on: off the board nobody would pay it
		return _go
	var line := row(10.0)
	_go.add_theme_font_size_override("font_size", 42)
	_go.size_flags_horizontal = SIZE_EXPAND_FILL
	line.add_child(_go)
	var other := button("Другая", _swap.bind(order), &"", "")
	other.name = "Another"
	other.custom_minimum_size = Vector2(136, 100)
	other.add_theme_font_size_override("font_size", 30)
	line.add_child(other)
	side_by_side(_go, other)
	return line


func _swap(order: Order) -> void:
	var fresh := SideJobs.replace(order, false)
	Career.save()
	_plan.show_orders(SideJobs.board(), District.of(VillageOrders.MAP))
	_plan.choose(fresh)


## What still hides in its building.
func _rumour(order: Order) -> Control:
	var find := Finds.behind(order)
	var line := row(10.0)
	var icon := TextureRect.new()
	icon.texture = load("res://ui/icons/find.svg")
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.custom_minimum_size = Vector2(30, 30)
	icon.size_flags_vertical = SIZE_SHRINK_CENTER
	icon.modulate = Look.ORANGE
	line.add_child(icon)
	var words := Look.label("Спрятано: %s" % find.title.to_lower(), &"Small")
	words.size_flags_horizontal = SIZE_EXPAND_FILL
	words.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	line.add_child(words)
	return line


## What is left between the sums and the button.
func _view_of(order: Order) -> Control:
	var room := spring()
	room.resized.connect(
		func() -> void:
			if room.size.y < PICTURE or room.get_child_count() > 0:
				return
			var shown := TextureRect.new()
			shown.texture = order.picture()
			if shown.texture == null:
				shown.texture = ToolCards.picture(ToolCards.of(order.tool))
				shown.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			shown.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			shown.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			shown.mouse_filter = MOUSE_FILTER_IGNORE
			shown.modulate = Color.WHITE if Career.is_open(order) else Color(1, 1, 1, 0.4)
			room.add_child(shown)
			shown.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 6)
	)
	return room


static func _opens_when(order: Order) -> String:
	var place := District.of(order.map)
	var wait_for := order.after if place.is_open() else place.after
	if wait_for:
		var before := Career.find(wait_for)
		return "Откроется после наряда № %d «%s»" % [before.number, before.title]
	var left_to_do := Advice.orders_before(order)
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
	var note := order.heading()
	if order.side == "":
		note += " · " + state
	words.add_child(Look.label(note, &"Note"))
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
		list.add_child(_pay_line("За каждый снос", order.each, left_over == 0, true))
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
	made.ready.connect(_fit.bind(made, 38 if kind else 32))
	return made


## Letters as big as the card has room for: a long name does not push it wide.
static func _fit(button: Button, most: int) -> void:
	var room := CARD - 2.0 * PAD
	for letters in range(most, 16, -2):
		button.add_theme_font_size_override("font_size", letters)
		if button.get_combined_minimum_size().x <= room:
			return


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
