class_name Advice
extends RefCounted
## What to do and to buy next, for the pages that tell the player.


## Nothing has been done yet: the first order starts without a page before it.
static func is_new() -> bool:
	return Career.done().is_empty() and Career.money() == 0


## The order that waits, or how much of everything is done.
static func next_step() -> String:
	var order := Career.next()
	if order:
		var before := (
			"Наряд %d: " % order.number if not Career.done().is_empty() else "Первый наряд: "
		)
		return before + order.title.to_lower()
	var extra := bonuses()
	if extra.x >= extra.y:
		return "Есть заявки из соседних сёл"
	return "Все наряды сданы, премий %d из %d" % [extra.x, extra.y]


## How many bonuses the brigade has in all places, and how many there are.
static func bonuses() -> Vector2i:
	var extra := Vector2i.ZERO
	for place in District.all():
		extra += place.bonuses()
	return extra


## The place that this order opens, or null.
static func opened_by(order: Order) -> District:
	for place in District.all():
		if place.after and place.after == order.id:
			return place
	return null


## The next unfinished order that a tool is meant for.
static func helps_in(tool: StringName) -> Order:
	for order in Career.orders():
		if order.each == 0 and order.tool == tool and not Career.is_done(order):
			return order
	return null


## What to buy next: the tool of the first order that lacks one, or else the cheapest that is left.
## Empty when everything is there.
static func wanted() -> StringName:
	for order in Career.orders():
		if order.each == 0 and not Career.is_done(order) and not Career.owns(order.tool):
			return order.tool
	var best := &""
	for tool in Career.PRICES:
		if not Career.owns(tool) and (best == &"" or Career.PRICES[tool] < Career.PRICES[best]):
			best = tool
	return best


## So many orders of its place have to be done before this one opens; if the place itself is still
## closed, it is the one that opens it.
static func orders_before(order: Order) -> int:
	if order.after:
		return 0 if Career.is_done(Career.find(order.after)) else 1
	var place := District.of(order.map)
	if not place.is_open():
		return 1
	var before := 0
	for other in place.orders:
		if other == order:
			break
		before += int(not Career.is_done(other))
	if Career.done().is_empty():
		return maxi(before - Career.OPEN + 1, mini(before, 1))
	return maxi(before - Career.OPEN + 1, 0)


## The modification to get next: the dearest that there is money for, or else the cheapest one for
## a tool that is there. Empty when there is none left.
static func wanted_mod() -> StringName:
	var best := {}
	for mod in Mods.ALL:
		if Career.owns(mod.id) or not Career.owns(mod.tool):
			continue
		var can := Career.can_buy(mod.id)
		var could: bool = not best.is_empty() and Career.can_buy(best.id)
		if best.is_empty() or can and not could or can == could and (mod.price > best.price) == can:
			best = mod
	return best.id if best else &""
