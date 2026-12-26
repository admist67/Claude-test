class_name Advice
extends RefCounted
## What to do and to buy next, for the pages that tell the player.


## Nothing has been done yet: the first order starts without a page before it.
static func is_new() -> bool:
	return Career.done_count() == 0 and Career.money() == 0


## The order that waits, or how much of the village is done.
static func next_step() -> String:
	var order := Career.next()
	if order:
		var before := "Наряд %d: " % order.number if Career.done_count() > 0 else "Первый наряд: "
		return before + order.title.to_lower()
	var extra := bonuses()
	if extra.x >= extra.y:
		return "Липовка сдана полностью"
	return "Липовка сдана, премий %d из %d" % [extra.x, extra.y]


## How many bonuses the brigade has, and how many there are; houses paid one by one are none.
static func bonuses() -> Vector2i:
	var extra := Vector2i.ZERO
	for one in Career.orders():
		if one.each:
			continue
		extra.y += one.bonuses.size()
		for i in one.bonuses.size():
			extra.x += int(Career.has_bonus(one, i))
	return extra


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
