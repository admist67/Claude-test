extends SceneTree
## Money, tools and progress of the brigade, without a map:
## godot --headless --path . -s res://tests/test_career.gd

const FILE := "user://test_career.cfg"
## Orders that a hammer is enough for: with those nobody can be stuck.
const BY_HAND: Array[StringName] = [&"shed", &"birches", &"izba", &"fences", &"barn", &"tower"]
const PLAYERS := 120
## What fits on the page of the brigade: letters of a task, and units of the other lines.
const TASK := 70
const LINE := 268.0
## So many boards of other work are looked at, of a brigade with less and with more.
const BOARDS := 40

var _failed := 0


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	Career.file = FILE
	_test_orders()
	_test_money()
	_test_again()
	_test_houses()
	_test_places()
	_test_finds()
	_test_file()
	_test_broken_files()
	_test_kept()
	_test_nobody_is_stuck()
	_test_mods()
	_test_side_jobs()
	_test_side_board()
	for end: String in ["", ".new", ".old"]:
		DirAccess.remove_absolute(FILE + end)
	print("career: %s" % ("ok" if _failed == 0 else "%d FAILED" % _failed))
	quit(1 if _failed else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
		printerr("[Failed] " + what)


## Every order is whole: it has a tool, words that fit, a place on the plan and two bonuses.
func _test_orders() -> void:
	Career.forget()
	var ids: Array[StringName] = []
	for order in Career.orders():
		var who := String(order.id)
		_check(order.id not in ids, "%s: there is only one of it" % who)
		ids.append(order.id)
		_check(Career.PRICES.has(order.tool), "%s: its tool can be bought" % who)
		_check(order.card() != null, "%s: its map is there" % who)
		_check(order.picture() != null, "%s: it has a picture" % who)
		_check(order.task.length() <= TASK, "%s: the task fits, %d" % [who, order.task.length()])
		_check(order.spots.size() > 0, "%s: it is on the plan" % who)
		_check(order.goal.has("text") and order.targets.size() > 0, "%s: it has a goal" % who)
		if order.each:
			_check(order.bonuses.size() == order.targets.size(), "%s: each is paid" % who)
			continue
		_check(order.bonuses.size() == 2, "%s: it has two bonuses" % who)
		for bonus in order.bonuses:
			var wide := Look.TEXT.get_string_size(bonus.text, 0, -1, 24).x
			_check(wide <= LINE, "%s: «%s» fits, %d" % [who, bonus.text, wide])
			_check(bonus.pay > 0 and bonus.pay < order.pay, "%s: a bonus is a bonus" % who)
	for id in ToolCards.ids():
		_check(Career.PRICES.has(id), "%s has a price" % id)


## Every main job pays for the tool that the next one is made for.
func _test_money() -> void:
	Career.forget()
	_check(Career.money() == 0 and Career.tools() == [&"hammer"], "one begins with a hammer")
	_check(Career.is_open(Career.orders()[0]), "the first order is open")
	_check(not Career.is_open(Career.orders()[1]), "and nothing else at first")
	_check(not Career.buy(&"saw"), "without money there is no saw")
	for order in Career.orders():
		_check(Career.is_open(order), "%s is open when it is next" % order.id)
		if not Career.owns(order.tool) and order.each == 0:
			_check(Career.PRICES[order.tool] <= Career.money() or not order.must, "needs its tool")
			if Career.can_buy(order.tool):
				Career.buy(order.tool)
			elif order.number <= 6:
				_check(false, "%s: the main jobs before pay for %s" % [order.id, order.tool])
		Career.settle(Career.bill(order, [], 0.0))
	_check(Career.money() >= 0, "money is never less than nothing")


## Done once more an order pays only what was not paid before.
func _test_again() -> void:
	Career.forget()
	var order := Career.orders()[0]
	var bill := Career.bill(order, [true, false], 3.7)
	_check(bill.total() == order.pay + order.bonuses[0].pay + 3 * Money.SCRAP, "the first bill")
	Career.settle(bill)
	_check(Career.money() == bill.total(), "is paid")
	bill = Career.bill(order, [true, true], 0.4)
	_check(bill.total() == order.bonuses[1].pay, "the second one has only the other bonus")
	Career.settle(bill)
	bill = Career.bill(order, [true, true], 0.0)
	_check(bill.total() == 0 and bill.had == [true, true], "the third one has nothing")
	_check(Career.is_open(order), "but it stays open")


## Each of the last houses is paid once; the order is done with the last of them.
func _test_houses() -> void:
	Career.forget()
	var last := Career.find(&"houses")
	_check(not Career.is_open(last), "the last houses wait")
	Career.settle(Career.bill(Career.find(last.after), [], 0.0))
	_check(Career.is_open(last), "for the tower")
	var some: Array[bool] = []
	for i in last.targets.size():
		some.append(i % 2 == 0)
	var bill := Career.bill(last, some, 0.0)
	_check(bill.total() == some.count(true) * last.each, "each house is paid")
	Career.settle(bill)
	_check(not Career.is_done(last), "some are still there")
	some.fill(true)
	bill = Career.bill(last, some, 0.0)
	_check(bill.total() == (last.targets.size() / 2) * last.each, "and only once")
	Career.settle(bill)
	_check(Career.is_done(last), "with the last one it is done")


## One place after the other: the big thing at the end of each opens the next one, and what is paid
## one by one is never in the way.
func _test_places() -> void:
	Career.forget()
	var number := 1
	for place in District.all():
		_check(place.is_open() == (place.after == &""), "%s waits" % place.title)
		_check(
			not place.is_open() or place == District.now(), "%s is where one works" % place.title
		)
		_check(place.picture() != null, "%s is seen from the air" % place.title)
		for order in place.orders:
			_check(order.map == place.map and order.number == number, "%s: %d" % [order.id, number])
			number += 1
	for place in District.all():
		_check(place.is_open(), "%s is open by now" % place.title)
		_check(Career.next() == place.orders[0], "%s comes next" % place.title)
		var there := place.orders.filter(Career.is_open).size()
		var least := 1 if place.after == &"" else 2
		_check(there >= least and there <= Career.OPEN, "%d are open there" % there)
		for order in place.orders:
			if order.each == 0:
				_check(Career.next() == order, "%s comes next" % order.id)
				Career.settle(Career.bill(order, [], 0.0))
	_check(Career.next().each > 0, "the leftovers come last")
	_check(Digger.count() == Digger.PARTS.size(), "the excavator is whole before them")
	Career.forget()


## What is found is kept for good and asked for nowhere again.
func _test_finds() -> void:
	Career.forget()
	for find in Finds.LIST:
		var order := Finds.order_of(find)
		_check(order != null and order.each == 0, "%s: its house comes back" % find.id)
		_check(Finds.behind(order) == find, "%s: is told about" % find.id)
		for text: String in [find.hint, find.line]:
			_check(text.length() <= TASK + 10, "%s: «%s» fits" % [find.id, text])
		Finds.take(find.id)
		Career.read()
		_check(Finds.has(find.id) and Finds.behind(order).is_empty(), "%s: is kept" % find.id)
		_check(find not in Finds.waiting(find.map), "%s: does not wait any more" % find.id)
	_check(Finds.count() == Finds.LIST.size(), "each counts once")
	for broken: Variant in [7, ["none", 3, "cat", "cat"], {"cat": true}]:
		Finds.take_saved(broken)
		_check(Finds.count() == (1 if broken is Array else 0), "broken lists do no harm")
	Career.forget()
	_check(Finds.count() == 0, "a new brigade begins without")


func _test_file() -> void:
	Career.forget()
	var order := Career.orders()[0]
	var bill := Career.bill(order, [false, true], 100.0)
	bill.chain = 1234
	Career.settle(bill)
	Career.buy(&"saw")
	var money := Career.money()
	Career.read()
	_check(Career.money() == money, "money is remembered")
	_check(Career.tools() == [&"hammer", &"saw"], "tools are remembered")
	_check(Career.is_done(order) and Career.has_bonus(order, 1), "and what has been done")
	_check(not Career.has_bonus(order, 0), "but not what has not")
	_check(Career._chain == 1234, "the best chain, too")


## A phone can die at any moment, and files can hold anything.
func _test_broken_files() -> void:
	Career.forget()
	Career.settle(Career.bill(Career.orders()[0], [], 0.0))
	var money := Career.money()
	Career.settle(Career.bill(Career.orders()[1], [], 0.0))
	var whole := FileAccess.get_file_as_bytes(FILE)
	for length: int in [0, 10, whole.size() / 2, whole.size() - 12]:
		FileAccess.open(FILE, FileAccess.WRITE).store_buffer(whole.slice(0, length))
		Career.read()
		_check(Career.money() == money, "half a file: the one before it counts, %d" % length)
	for end: String in [".new", ".old"]:
		DirAccess.remove_absolute(FILE + end)
	for line: String in [
		"money=-5", "money=[]", "tools=5", 'tools=[1, null, "bazooka"]', "orders=[]", "chain={}"
	]:
		FileAccess.open(FILE, FileAccess.WRITE).store_string(
			'[career]\n%s\nwhole=true\n[kept]\norder=7\nmet="x"\n' % line
		)
		Career.read()
		_check(Career.money() == 0 and Career.tools() == [&"hammer"], "nonsense: %s" % line)
	Career.forget()


## Finished work that was not handed in when the phone closed the game.
func _test_kept() -> void:
	Career.forget()
	var order := Career.orders()[0]
	var made := Career.bill(order, [true, false], 2.0)
	made.chain = 2401
	Career.keep(made)
	Career.read()
	_check(not Career.is_done(order), "kept is not paid yet")
	var bill := Career.take_kept()
	_check(bill != null and bill.order == order, "it is there after a start")
	_check(bill.chain == 2401, "with its best blow")
	_check(Career.is_done(order) and Career.money() == bill.total(), "and gets paid")
	_check(Career.take_kept() == null, "once")
	Career.keep(Career.bill(Career.orders()[1], [], 0.0))
	Career.keep(null)
	Career.read()
	_check(Career.take_kept() == null, "begun anew it is forgotten")


## Whoever buys and does whatever comes to mind always has something left that can be done.
func _test_nobody_is_stuck() -> void:
	seed(11)
	for player in PLAYERS:
		Career.forget()
		while Career.next():
			for tool: StringName in Career.PRICES:
				if randf() < 0.4 and Career.can_buy(tool):
					Career.buy(tool)
			var ways: Array[Order] = []
			for order in Career.orders():
				if Career.is_open(order) and _can(order) and _is_worth_it(order):
					ways.append(order)
			if ways.is_empty():
				_check(false, "stuck with %d roubles and %s" % [Career.money(), Career.tools()])
				return
			var job: Order = ways.pick_random()
			var met: Array[bool] = []
			for i in job.bonuses.size():
				met.append(randf() < 0.3 or (job.each and i == randi() % 7))
			if job.each and not met.has(true):
				continue
			Career.settle(Career.bill(job, met, 0.0))


func _test_mods() -> void:
	Career.forget()
	var ids: Array[StringName] = []
	for mod in Mods.ALL:
		var who := String(mod.id)
		_check(mod.id not in ids and not Career.PRICES.has(mod.id), "%s: one of it" % who)
		ids.append(mod.id)
		_check((mod.line as String).length() <= 95, "%s: the line fits" % who)
		_check((mod.hint as String).length() <= 60, "%s: the hint fits" % who)
		for end: String in ["res://ui/icons/mods/%s.svg", "res://ui/cards/mods/%s.webp"]:
			_check(ResourceLoader.exists(end % who), "%s: its picture is there" % who)
	for tool in ToolCards.ids():
		_check(Mods.of_tool(tool).size() == 2, "%s has two modifications" % tool)
	Career._money = 100_000
	_check(not Career.can_buy(&"diamond"), "nothing for a saw without a saw")
	Career.buy(&"saw")
	var money := Career.money()
	_check(Career.buy(&"diamond") and not Career.buy(&"diamond"), "it is bought once")
	_check(Career.money() == money - Career.price(&"diamond"), "for its price")
	_check(Mods.fitted(&"saw") == &"diamond", "and is fitted at once")
	_check(Career.tools() == [&"hammer", &"saw"], "it is no tool")
	Career.read()
	_check(Career.owns(&"diamond") and Mods.fitted(&"saw") == &"diamond", "it is remembered")
	Mods.fit(&"saw", &"")
	Career.save()
	Career.read()
	_check(Career.owns(&"diamond") and Mods.fitted(&"saw") == &"", "taken off, too")
	Mods.fit(&"saw", &"diamond")
	Mods.trial = &"pole"
	Mods.fit(&"saw", &"pole")
	_check(Mods.fitted(&"saw") == &"pole", "what is tried is in the hand")
	_check(Mods.to_save()["saw"] == "diamond", "but what was there before is written down")
	Mods.trial = &""
	_check(Mods.fitted(&"saw") == &"diamond", "and comes back")
	Career._owned.append_array([&"heavy", &"maul", &"cannon"] as Array[StringName])
	Career._money = Career.price(&"pole") + 100
	_check(
		not Career.can_buy(&"grape") and Advice.wanted_mod() == &"pole",
		"one looks for what one can pay"
	)


## Whatever comes up is whole: words that fit, wishes that can come true with what one has.
func _test_side_jobs() -> void:
	seed(5)
	var seen: Dictionary[String, int] = {}
	for i in BOARDS * SideJobs.BOARD:
		Career.forget()
		for id: StringName in Career.PRICES:
			if randf() < (i % 5) * 0.25:
				Career._owned.append(id)
		for mod in Mods.ALL:
			if Career.owns(mod.tool) and i % 2:
				Career._owned.append(mod.id)
		for order in Career.orders():
			Career._done[order.id] = [] as Array[int]
		var order := SideJobs.board()[i % SideJobs.BOARD]
		var who := "%s, %s" % [order.title, order.id]
		seen[order.title] = seen.get(order.title, 0) + 1
		_check(Career.is_open(order), "%s: is open" % who)
		_check(Career.find(order.id) == order, "%s: is found" % who)
		_check(order.task.length() <= TASK and "%" not in order.task, "%s: the task fits" % who)
		_check(not order.targets.is_empty() and not order.spots.is_empty(), "%s: a goal" % who)
		_check(order.bonuses.size() == 2, "%s: two wishes" % who)
		_check(order.card() != null, "%s: a picture" % who)
		for bonus in order.bonuses:
			var wide := Look.TEXT.get_string_size(bonus.text, 0, -1, 24).x
			_check(wide <= LINE, "%s: «%s» fits, %d" % [who, bonus.text, wide])
			_check(bonus.pay > 0 and bonus.pay < order.pay, "%s: a wish is a wish" % who)
			_check(bonus.get("mod", &"") not in [&"climb", &"diamond"], "%s: can come true" % who)
		_check(order.bonuses[0].text != order.bonuses[1].text, "%s: two different ones" % who)
	_check(seen.size() == SideJobs.WORKS.size(), "every kind of work comes up: %s" % seen)


## What is done pays and makes room for another one; all of it is remembered.
func _test_side_board() -> void:
	Career.forget()
	_check(not SideJobs.is_open(), "one begins with the orders")
	for order in Career.orders().slice(0, SideJobs.AFTER):
		Career._done[order.id] = [] as Array[int]
	var board := SideJobs.board().duplicate()
	var first: Order = board[0]
	Career.save()
	Career.read()
	for i in board.size():
		var same := SideJobs.board()[i]
		_check(same.id == board[i].id and same.task == board[i].task, "%d is remembered" % i)
		_check(same.pay == board[i].pay and same.look == board[i].look, "%d as it was" % i)
	var bill := Career.bill(first, [true, true], 0.0)
	_check(bill.total() == first.pay + first.bonuses[0].pay + first.bonuses[1].pay, "work is paid")
	var money := Career.money()
	Career.settle(bill)
	_check(Career.money() == money + bill.total(), "at once")
	_check(SideJobs.done() == 1 and SideJobs.board()[0].id != first.id, "and another one comes")
	_check(SideJobs.board()[0].title != first.title, "of another kind")
	_check(SideJobs.board()[1].id == board[1].id, "the others stay")
	_check(not Career.is_done(first) and Career.find(first.id) == null, "it is no order")
	Career.read()
	_check(SideJobs.done() == 1, "how many were done is remembered")
	for broken: Variant in [7, {"board": 3}, {"board": [[1]], "done": -4}, {"board": [["a", []]]}]:
		SideJobs.take_saved(broken)
		_check(SideJobs.board().size() == SideJobs.BOARD, "a broken board is thrown again")
	Career.forget()


func _can(order: Order) -> bool:
	if order.each or order.id in BY_HAND or Career.owns(order.tool):
		return true
	if order.must:
		return false
	return [&"charge", &"rocket", &"beacon", &"barrel"].any(Career.owns)


func _is_worth_it(order: Order) -> bool:
	if not Career.is_done(order):
		return true
	for i in order.bonuses.size():
		if not Career.has_bonus(order, i):
			return true
	return false
