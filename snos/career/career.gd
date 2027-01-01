class_name Career
extends RefCounted
## What the player has earned in the brigade: money, tools and finished orders. Written down after
## every change; if a phone dies in the middle of writing, the copy beside it takes over.

const SECTION := "career"
const DONE := "orders"
## The last section, with one key: without it the file was not written to its end.
const END := "end"
const KEPT := "kept"
const MOST_MONEY := 9_999_999
const MOST_PARTS := 99_999
const FIRST_TOOL := &"hammer"
## So many unfinished orders are open at once, after the very first one.
const OPEN := 3
## What the tools cost, the cheapest first.
const PRICES: Dictionary[StringName, int] = {
	&"hammer": 0,
	&"saw": 1400,
	&"charge": 1900,
	&"winch": 2900,
	&"disc": 3000,
	&"cannon": 3500,
	&"breaker": 4500,
	&"barrel": 8000,
	&"rocket": 10000,
	&"beacon": 15000,
}

static var news := News.new()
## Tests use a file of their own.
static var file := "user://career.cfg"
## Bought and not tried yet: the next order begins with it in the hand.
static var newest := &""

static var _money := 0
## Ids of tools and of modifications.
static var _owned: Array[StringName] = []
## Order.id -> numbers of the bonuses that were paid, for every order that is done.
static var _done: Dictionary[StringName, Array] = {}
## The most parts that ever fell from one blow in an order that counts them.
static var _chain := 0
static var _orders: Array[Order] = []
## Finished but not handed in yet, see keep().
static var _kept: Bill


class News:
	extends RefCounted
	signal changed


## What an order brings in when it is handed over, see Career.bill().
class Bill:
	extends RefCounted
	var order: Order
	## Roubles; 0 if it was paid before.
	var pay := 0
	## For every bonus of the order: roubles, 0 if missed or paid before.
	var bonuses: Array[int] = []
	var met: Array[bool] = []
	var had: Array[bool] = []
	var tonnes := 0.0
	var scrap := 0
	## Parts that fell from the best blow, if the order counts them.
	var chain := 0
	## Houses that came down this time, paid or not, if each of them counts.
	var things := 0

	func total() -> int:
		var sum := pay + scrap
		for one in bonuses:
			sum += one
		return sum


static func _static_init() -> void:
	read()


## Of all places, in the order of their numbers.
static func orders() -> Array[Order]:
	if _orders.is_empty():
		for place in District.all():
			_orders.append_array(place.orders)
	return _orders


## Also of a request on the board of work beside.
static func find(id: StringName) -> Order:
	for order in orders():
		if order.id == id:
			return order
	return SideJobs.find(id)


static func money() -> int:
	return _money


## A tool or a modification.
static func owns(id: StringName) -> bool:
	return id in _owned


## In the order of the strip.
static func tools() -> Array[StringName]:
	return ToolCards.ids().filter(owns)


## Of a tool or a modification; less than nothing for what is not for sale.
static func price(id: StringName) -> int:
	return PRICES[id] if PRICES.has(id) else Mods.of(id).get("price", -1)


## A modification only for a tool that is there.
static func can_buy(id: StringName) -> bool:
	var cost := price(id)
	var whose: StringName = Mods.of(id).get("tool", FIRST_TOOL)
	return cost >= 0 and not owns(id) and _money >= cost and owns(whose)


## A modification is fitted at once.
static func buy(id: StringName) -> bool:
	if not can_buy(id):
		return false
	_money -= price(id)
	_owned.append(id)
	newest = id
	var mod := Mods.of(id)
	if mod:
		newest = mod.tool
		Mods.fit(newest, id)
	save()
	return true


static func is_done(order: Order) -> bool:
	if order.each:
		return (_done.get(order.id, []) as Array).size() >= order.targets.size()
	return _done.has(order.id)


static func has_bonus(order: Order, which: int) -> bool:
	return which in _done.get(order.id, [])


## The orders that are done, the first one first.
static func done() -> Array[Order]:
	var list: Array[Order] = []
	for id in _done:
		var order := find(id)
		if order and is_done(order):
			list.append(order)
	return list


## Done ones can be done again; of the others the first few of every open place wait. In the
## beginning it is only one, so that there is nothing to choose before the first blow.
static func is_open(order: Order) -> bool:
	if order.side:
		return SideJobs.is_open()
	return is_done(order) or Advice.orders_before(order) == 0


## The first open one that is still to be done, or null when all are. What is paid one by one waits
## until nothing else is left.
static func next() -> Order:
	var left_over: Order
	for order in orders():
		if is_done(order) or not is_open(order):
			continue
		if order.each == 0:
			return order
		if left_over == null:
			left_over = order
	return left_over


## What the handed over work is worth now. `met` tells of every bonus whether it was earned.
static func bill(order: Order, met: Array[bool], tonnes: float) -> Bill:
	var made := Bill.new()
	made.order = order
	made.pay = 0 if _done.has(order.id) else order.pay
	for i in order.bonuses.size():
		made.met.append(i < met.size() and met[i])
		made.had.append(has_bonus(order, i))
		made.bonuses.append(order.bonuses[i].pay if made.met[i] and not made.had[i] else 0)
	made.tonnes = tonnes
	made.scrap = Money.for_scrap(tonnes)
	return made


## Writes down what is finished but not handed in, for the case that the phone closes the game in
## the background. Null forgets it.
static func keep(finished: Bill) -> void:
	if finished != _kept:
		_kept = finished
		save()


## Pays what was kept when the game was closed, and tells what it was; null if there is nothing.
static func take_kept() -> Bill:
	var finished := _kept
	if finished:
		settle(finished)
	return finished


## Pays and remembers it.
static func settle(paid: Bill) -> void:
	_kept = null
	if paid.order.side:
		if SideJobs.replace(paid.order, true):  # else it has been paid before
			_earn(paid.total())
		save()
		return
	var bonuses: Array = _done.get(paid.order.id, [])
	for i in paid.met.size():
		if paid.met[i] and i not in bonuses:
			bonuses.append(i)
	_done[paid.order.id] = bonuses
	_chain = maxi(_chain, paid.chain)
	_earn(paid.total())
	save()


static func forget() -> void:
	_money = 0
	_owned = [FIRST_TOOL]
	Mods.take_saved({})
	SideJobs.take_saved({})
	Finds.take_saved([])
	_done.clear()
	_kept = null
	_chain = 0
	save()


static func _earn(sum: int) -> void:
	_money = clampi(_money + sum, 0, MOST_MONEY)


## Reads the file, or the copy before it if that one is broken. What makes no sense is left out.
static func read() -> void:
	_money = 0
	_owned = [FIRST_TOOL]
	Mods.take_saved({})
	SideJobs.take_saved({})
	Finds.take_saved([])
	_done.clear()
	_kept = null
	_chain = 0
	for path: String in [file, file + ".new", file + ".old"]:
		var saved := _open(path)
		if saved:
			_take(saved)
			return


## A file that was written to its end, or null.
static func _open(path: String) -> ConfigFile:
	var saved := ConfigFile.new()
	if not FileAccess.file_exists(path) or saved.load(path) != OK:
		return null
	return saved if saved.has_section_key(END, "whole") else null


static func _take(saved: ConfigFile) -> void:
	var sum: Variant = saved.get_value(SECTION, "money", 0)
	if sum is int:
		_money = clampi(sum, 0, MOST_MONEY)
	var chain: Variant = saved.get_value(SECTION, "chain", 0)
	_chain = clampi(chain, 0, MOST_PARTS) if chain is int else 0
	var owned: Variant = saved.get_value(SECTION, "tools", [])
	if owned is Array:
		for id: Variant in owned:
			if id is String and price(id) >= 0 and not owns(id):
				_owned.append(StringName(id))
	Mods.take_saved(saved.get_value(SECTION, "fitted", {}))
	SideJobs.take_saved(saved.get_value(SECTION, "side", {}))
	Finds.take_saved(saved.get_value(SECTION, "finds", []))
	var done: Variant = saved.get_value(SECTION, DONE, {})
	if done is Dictionary:
		for id: Variant in done:
			if id is String and done[id] is Array:
				_done[StringName(id)] = (done[id] as Array).filter(
					func(which: Variant) -> bool: return which is int
				)
	_take_kept(saved)


static func _take_kept(saved: ConfigFile) -> void:
	var order := find(StringName(str(saved.get_value(KEPT, "order", ""))))
	var tonnes: Variant = saved.get_value(KEPT, "tonnes", 0.0)
	var met: Variant = saved.get_value(KEPT, "met", [])
	if order == null or tonnes is not float or met is not Array:
		return
	var list: Array[bool] = []
	for one: Variant in met:
		list.append(one is bool and one)
	_kept = bill(order, list, tonnes)
	var chain: Variant = saved.get_value(KEPT, "chain", 0)
	if chain is int:
		_kept.chain = clampi(chain, 0, MOST_PARTS)


## Everything, right now.
static func save() -> void:
	var saved := ConfigFile.new()
	saved.set_value(SECTION, "version", 1)
	saved.set_value(SECTION, "money", _money)
	saved.set_value(SECTION, "chain", _chain)
	saved.set_value(SECTION, "tools", _owned.map(func(id: StringName) -> String: return String(id)))
	saved.set_value(SECTION, "fitted", Mods.to_save())
	saved.set_value(SECTION, "side", SideJobs.to_save())
	saved.set_value(SECTION, "finds", Finds.to_save())
	var done := {}
	for id in _done:
		done[String(id)] = _done[id]
	saved.set_value(SECTION, DONE, done)
	if _kept:
		saved.set_value(KEPT, "order", String(_kept.order.id))
		saved.set_value(KEPT, "met", _kept.met)
		saved.set_value(KEPT, "tonnes", _kept.tonnes)
		saved.set_value(KEPT, "chain", _kept.chain)
	saved.set_value(END, "whole", true)
	var fresh := file + ".new"
	# On a full phone save() says that all went well and leaves an empty file.
	if saved.save(fresh) == OK and _open(fresh):
		if _open(file):
			DirAccess.rename_absolute(file, file + ".old")
		DirAccess.rename_absolute(fresh, file)
	else:
		push_warning("the progress of the brigade could not be written")
	news.changed.emit()
