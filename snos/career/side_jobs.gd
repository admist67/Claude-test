class_name SideJobs
extends RefCounted
## Work beside the orders of the brigade, without an end: three requests at a time from villages
## around, each made up of a kind of work, places, weather and two extra wishes. They are paid
## every time, and there everything stands that has long been cleared away in Lipovka.

## So many orders come first.
const AFTER := 3
const BOARD := 3
const ID := "side_"
## A request that looks like its neighbour is thrown again so many times.
const TRIES := 12
const MOST_DONE := 99_999

## `slot` is where it hangs: small, middle and big work. `kinds` are buildings; with `much` so many
## of the nearest `of` have to come down, else one of them that is picked. `tools` are good for it,
## the best first. `scrap` is what a wish for scrap may ask for, in tonnes.
const WORKS: Array[Dictionary] = [
	{
		"slot": 0,
		"title": "Удобства во дворе",
		"task": "Провели воду: снесите %s туалета, любых.",
		"goal": "Снести туалеты",
		"kinds": ["outhouse"],
		"much": [[2, "два"], [3, "три"]],
		"of": 4,
		"down": 0.5,
		"tools": [&"hammer", &"cannon", &"disc"],
		"scrap": [2, 4],
		"pay": 1300,
	},
	{
		"slot": 0,
		"title": "Теплицы",
		"task": "Обе теплицы протекают: разбейте их.",
		"goal": "Разбить теплицы",
		"kinds": ["greenhouse"],
		"much": [[2, ""]],
		"of": 2,
		"down": 0.5,
		"tools": [&"hammer", &"disc", &"cannon"],
		"scrap": [3, 6],
		"pay": 1300,
	},
	{
		"slot": 0,
		"title": "Старая баня",
		"task": "Баня сгнила: разберите её до основания.",
		"goal": "Снести баню",
		"kinds": ["banya"],
		"down": 0.6,
		"tools": [&"saw", &"charge", &"hammer"],
		"scrap": [6, 9],
		"pay": 1400,
	},
	{
		"slot": 0,
		"title": "Сараи",
		"task": "Сараи покосились: снесите %s, любые.",
		"goal": "Снести сараи",
		"kinds": ["shed"],
		"much": [[2, "два"], [3, "три"]],
		"of": 4,
		"down": 0.5,
		"tools": [&"hammer", &"winch", &"charge"],
		"scrap": [4, 7],
		"pay": 1500,
	},
	{
		"slot": 0,
		"title": "Скамейки",
		"task": "Улице обещали новые скамейки: разломайте %s старых.",
		"goal": "Разломать скамейки",
		"kinds": ["garden_bench"],
		"much": [[5, "пять"], [6, "шесть"]],
		"of": 8,
		"down": 0.4,
		"tools": [&"hammer", &"disc", &"saw"],
		"scrap": [2, 5],
		"pay": 1100,
	},
	{
		"slot": 0,
		"title": "Сено на ферме",
		"task": "Сено отсырело: раскидайте %s копны, любые.",
		"goal": "Раскидать сено",
		"kinds": ["haystack", "bale"],
		"much": [[3, "три"], [4, "четыре"]],
		"of": 5,
		"near": -70.0,
		"down": 0.4,
		"tools": [&"hammer", &"cannon", &"barrel"],
		"scrap": [3, 6],
		"pay": 1200,
	},
	{
		"slot": 0,
		"title": "Поленницы",
		"task": "В посёлок провели газ: развалите %s поленницы.",
		"goal": "Развалить поленницы",
		"kinds": ["woodpile"],
		"much": [[3, "три"], [4, "четыре"]],
		"of": 5,
		"down": 0.4,
		"tools": [&"hammer", &"charge", &"cannon"],
		"scrap": [3, 6],
		"pay": 1200,
	},
	{
		"slot": 1,
		"title": "Изба",
		"task": "Изба пустует десять лет: обрушьте её.",
		"goal": "Обрушить избу",
		"kinds": ["izba", "izba_veranda"],
		"down": 0.6,
		"tools": [&"charge", &"saw", &"cannon"],
		"scrap": [25, 32],
		"pay": 2200,
	},
	{
		"slot": 1,
		"title": "Каменный дом",
		"task": "По стене каменного дома пошла трещина. Помогите ей.",
		"goal": "Обрушить дом",
		"kinds": ["cottage"],
		"down": 0.6,
		"tools": [&"cannon", &"breaker", &"rocket"],
		"scrap": [45, 60],
		"pay": 2800,
	},
	{
		"slot": 1,
		"title": "Липы",
		"task": "Липы дотянулись до проводов: свалите %s, любые.",
		"goal": "Свалить липы",
		"kinds": ["linden"],
		"much": [[3, "три"], [4, "четыре"]],
		"of": 6,
		"down": 0.6,
		"tools": [&"saw", &"disc", &"cannon"],
		"scrap": [2, 5],
		"pay": 1900,
	},
	{
		"slot": 1,
		"title": "Берёзы",
		"task": "Под берёзами пойдёт дорога: свалите %s, любые.",
		"goal": "Свалить берёзы",
		"kinds": ["birch"],
		"much": [[4, "четыре"], [5, "пять"]],
		"of": 7,
		"down": 0.6,
		"tools": [&"saw", &"disc", &"winch"],
		"scrap": [2, 5],
		"pay": 2000,
	},
	{
		"slot": 1,
		"title": "Столбы",
		"task": "Провода убирают под землю: свалите %s столба, любых.",
		"goal": "Свалить столбы",
		"kinds": ["pole", "pole_lamp"],
		"much": [[3, "три"], [4, "четыре"]],
		"of": 5,
		"down": 0.5,
		"tools": [&"saw", &"cannon", &"disc"],
		"scrap": [2, 6],
		"pay": 2000,
	},
	{
		"slot": 1,
		"title": "Остановка",
		"task": "Автобус теперь ходит другой дорогой: уберите остановку.",
		"goal": "Снести остановку",
		"kinds": ["bus_stop"],
		"down": 0.6,
		"tools": [&"breaker", &"charge", &"cannon"],
		"scrap": [14, 20],
		"pay": 1800,
	},
	{
		"slot": 1,
		"title": "Все три бани",
		"task": "Вместо бань строят одну большую: снесите все три.",
		"goal": "Снести бани",
		"kinds": ["banya"],
		"much": [[3, ""]],
		"of": 3,
		"down": 0.6,
		"tools": [&"charge", &"saw", &"cannon"],
		"scrap": [18, 28],
		"pay": 3000,
	},
	{
		"slot": 2,
		"title": "Два этажа",
		"task": "Дом расселили: снесите двухэтажку.",
		"goal": "Снести двухэтажку",
		"kinds": ["two_storey"],
		"down": 0.6,
		"tools": [&"beacon", &"rocket", &"barrel"],
		"scrap": [160, 200],
		"pay": 4200,
	},
	{
		"slot": 2,
		"title": "Амбар",
		"task": "Амбар держится на честном слове: уроните его.",
		"goal": "Уронить амбар",
		"kinds": ["barn"],
		"down": 0.6,
		"tools": [&"cannon", &"winch", &"saw"],
		"scrap": [9, 14],
		"pay": 3200,
	},
	{
		"slot": 2,
		"title": "Башня",
		"task": "Башня пустая и ржавая: уроните её, куда хотите.",
		"goal": "Уронить башню",
		"kinds": ["tower"],
		"down": 0.5,
		"tools": [&"rocket", &"charge", &"cannon"],
		"scrap": [50, 70],
		"pay": 3800,
	},
	{
		"slot": 2,
		"title": "Три дома",
		"task": "Здесь пройдёт трасса: снесите три дома, любые.",
		"goal": "Снести дома",
		"kinds": ["izba", "izba_veranda", "cottage"],
		"much": [[3, ""]],
		"of": 5,
		"down": 0.6,
		"tools": [&"beacon", &"rocket", &"barrel"],
		"scrap": [90, 130],
		"pay": 5500,
	},
	{
		"slot": 2,
		"title": "Разом",
		"task": "Покажите соседям класс: обрушьте одним ударом %s частей.",
		"goal": "%s частей разом",
		"missed": "Осталось слишком мало частей",
		"kinds": ["two_storey"],
		"parts": [[1000, "1 000"], [1800, "1 800"], [2400, "2 400"]],
		"tools": [&"barrel", &"beacon", &"charge"],
		"scrap": [150, 210],
		"pay": 4000,
	},
]
## What a wish says besides: a kind of small things of the same yard, and how it is called.
const NEAR := {
	"well": "колодец",
	"cart": "телегу",
	"doghouse": "будку",
	"swing": "качели",
	"yard_table": "стол во дворе",
	"water_tank": "бак с водой",
	"greenhouse": "теплицу",
	"outhouse": "туалет",
	"woodpile": "поленницу",
	"clothesline": "бельё",
}
## Modification -> kinds of things it takes far too long for alone, or none if it is so for all: the
## harness breaks nothing, and the diamond chain is slow in wood.
const NOT_ALONE := {
	&"climb": [],
	&"diamond": [],
	&"maul": ["shed", "woodpile", "greenhouse"],
	&"wedge": ["cottage"],
	&"grape": ["izba", "izba_veranda", "cottage"],
	&"chainshot": ["izba", "izba_veranda", "cottage"],
}
const NUMBERS := {4: "четыре", 5: "пять", 6: "шесть", 7: "семь", 8: "восемь"}
const BLASTING: Array[StringName] = [&"charge", &"rocket", &"beacon", &"barrel", &"blasting"]
## Villages, and the weather there as StyleVariants calls it.
const VILLAGES: Array[String] = [
	"Осиновка",
	"Заречье",
	"Малиновка",
	"Каменка",
	"Ольховка",
	"Дубки",
	"Старый Брод",
	"Верхний Луг",
	"Грачи",
	"Мостовое",
	"Хвощи",
	"Тихая",
]
const WEATHER := {
	"golden": "ясный вечер",
	"rain": "после дождя",
	"haze": "закат",
	"october": "золотая осень",
	"dusk": "сумерки",
	"storm": "перед грозой",
}
## Half the side of a frame on the plan, in metres.
const HOUSE := 4.4
const THING := 1.7

## What hangs on the board: [seed, what the brigade had when it came].
static var _board: Array = []
static var _done := 0
static var _made: Array[Order] = []


static func is_open() -> bool:
	return Career.done().size() >= AFTER


## So many were done.
static func done() -> int:
	return _done


static func board() -> Array[Order]:
	if _made.size() != BOARD:
		_made.clear()
		var there := _board.size()
		for slot in BOARD:
			if slot >= there:
				_board.append(_throw(slot))
			_made.append(_make(slot, _board[slot][0], _board[slot][1]))
		if there < BOARD:
			Career.save()
	return _made


## A request on the board by its Order.id, or nothing.
static func find(id: StringName) -> Order:
	if String(id).begins_with(ID):
		for order in board():
			if order.id == id:
				return order
	return null


## This one is taken off the board and another one of its size comes: it was done, or nobody wants
## it. Returns the new one.
static func replace(order: Order, was_done: bool) -> Order:
	var slot := board().find(find(order.id))
	if slot < 0:
		return null
	_done = mini(_done + int(was_done), MOST_DONE)
	_board[slot] = _throw(slot)
	_made[slot] = _make(slot, _board[slot][0], _board[slot][1])
	return _made[slot]


static func to_save() -> Dictionary:
	return {"board": _board, "done": _done}


static func take_saved(saved: Variant) -> void:
	_board = []
	_made.clear()
	_done = 0
	if saved is not Dictionary:
		return
	var many: Variant = saved.get("done", 0)
	_done = clampi(many, 0, MOST_DONE) if many is int else 0
	var list: Variant = saved.get("board", [])
	if list is not Array:
		return
	for one: Variant in list:
		if one is not Array or one.size() != 2 or one[0] is not int or one[1] is not Array:
			_board = []
			return
		_board.append([one[0], one[1].filter(func(id: Variant) -> bool: return id is String)])
	_board = _board.slice(0, BOARD)


## A new seed for this place on the board, other work than now and than the two beside it.
static func _throw(slot: int) -> Array:
	var had: Array = []
	for id: StringName in Career.tools():
		had.append(String(id))
	for mod in Mods.ALL:
		if Career.owns(mod.id):
			had.append(String(mod.id))
	var before := _made[slot].title if slot < _made.size() else ""
	var made := [randi(), had]
	for i in TRIES:
		if _make(slot, made[0], had).title != before:
			break
		made[0] = randi()
	return made


static func _make(slot: int, from: int, had: Array) -> Order:
	var random := RandomNumberGenerator.new()
	random.seed = from
	var works := WORKS.filter(func(one: Dictionary) -> bool: return one.slot == slot)
	var work: Dictionary = works[random.randi_range(0, works.size() - 1)]
	var line := {
		"id": StringName("%s%d_%d" % [ID, slot, from]),
		"side": VILLAGES[random.randi_range(0, VILLAGES.size() - 1)],
		"look": WEATHER.keys()[random.randi_range(0, WEATHER.size() - 1)],
		"title": work.title,
		"tool": _best_tool(work.tools, had),
		"pay": roundi(work.pay * random.randf_range(0.9, 1.2) / 50.0) * 50,
		"missed": work.get("missed", ""),
		# The name of Lipovka at its entrance.
		"away": [["sign_board", 3.0, 15.8]],
	}
	_pick_targets(line, work, random)
	line.advice = (
		"%s: %s, всё стоит как в Липовке. Платят каждый раз." % [line.side, WEATHER[line.look]]
	)
	line.bonuses = _wishes(line, work, had, random)
	return Order.new(line, VillageOrders.MAP, slot + 1)


static func _best_tool(good: Array, had: Array) -> StringName:
	for tool: StringName in good:
		if String(tool) in had:
			return tool
	return good[0]


## What it is about, where one begins and what the plan shows.
static func _pick_targets(
	line: Dictionary, work: Dictionary, random: RandomNumberGenerator
) -> void:
	var spots: Array = []
	for kind: String in work.kinds:
		for at in VillageLayout.places(kind):
			spots.append([kind, at.x, at.y])
	var words := ""
	if work.has("much"):
		var much: Array = work.much[random.randi_range(0, work.much.size() - 1)]
		words = much[1]
		var middle: float = work.get("near", spots[random.randi_range(0, spots.size() - 1)][2])
		spots.sort_custom(
			func(a: Array, b: Array) -> bool: return absf(a[2] - middle) < absf(b[2] - middle)
		)
		spots = spots.slice(0, work.of)
		line.goal = {"kind": &"each", "need": much[0], "down": work.down}
	else:
		spots = [spots[random.randi_range(0, spots.size() - 1)]]
		if work.has("parts"):
			var parts: Array = work.parts[random.randi_range(0, work.parts.size() - 1)]
			words = parts[1]
			line.goal = {"kind": &"blow", "parts": parts[0]}
		else:
			line.goal = {"kind": &"down", "need": work.down}
	line.task = work.task % words if "%s" in work.task else work.task
	line.goal.text = work.goal % words if "%s" in work.goal else work.goal
	line.targets = spots
	line.pin = Vector2(0, -62 if spots.size() == 1 else 0)
	line.spots = []
	var along := 0.0
	for spot: Array in spots:
		var half := HOUSE if work.slot == 2 or work.scrap[0] > 20 else THING
		line.spots.append([spot[1] - half, spot[2] - half, half * 2.0, half * 2.0])
		along += spot[2] / spots.size()
	# From the road, looking at the nearest one.
	var from := Vector2(0.0, clampf(along, -84.0, 24.0))
	var near: Array = spots[0]
	for spot: Array in spots:
		if (
			from.distance_to(Vector2(spot[1], spot[2]))
			< from.distance_to(Vector2(near[1], near[2]))
		):
			near = spot
	var way := Vector2(near[1], near[2]) - from
	line.start = [from.x, from.y, rad_to_deg(atan2(-way.x, -way.y))]


## Two extra wishes of different kinds, those that make sense for the work.
static func _wishes(
	line: Dictionary, work: Dictionary, had: Array, random: RandomNumberGenerator
) -> Array:
	var ways: Array[Dictionary] = []
	var single: bool = not work.has("much")
	if single and not work.has("parts"):
		var share: float = [0.4, 0.5, 0.6][random.randi_range(0, 2)]
		ways.append(
			{"kind": &"blow", "share": share, "text": "%d %% с одного удара" % roundi(share * 100)}
		)
		var yard := VillageLayout.lot_at(Vector2(line.targets[0][1], line.targets[0][2]))
		if yard.has_area() and line.tool in [&"cannon", &"rocket", &"beacon", &"disc", &"winch"]:
			ways.append(
				{
					"kind": &"outside",
					"area": [yard.position.x, yard.position.y, yard.size.x, yard.size.y],
					"text": "Не заходя во двор"
				}
			)
	var near := _neighbour(line.targets, random)
	if near:
		ways.append(near)
	if work.has("parts"):
		var more := roundi(line.goal.parts * 1.35 / 100.0) * 100
		ways.append({"kind": &"blow", "parts": more, "text": "А лучше %s" % Money.number(more)})
	elif work.has("much") or line.tool not in BLASTING:
		ways.append({"kind": &"only", "not": BLASTING, "text": "Без взрывов"})
	var by := _by_one_tool(work, had, random)
	if by:
		ways.append(by)
	if not single and line.goal.need < work.of:
		var all: Dictionary = line.goal.duplicate()
		all.merge({"need": work.of, "text": "Все %s" % NUMBERS[work.of]}, true)
		ways.append(all)
	var tonnes: int = random.randi_range(work.scrap[0], work.scrap[1])
	ways.append({"kind": &"scrap", "tonnes": tonnes, "text": "Лома на %d т" % tonnes})
	var chosen: Array = []
	while chosen.size() < 2 and ways:
		var one: Dictionary = ways.pop_at(random.randi_range(0, ways.size() - 1))
		# "Without blasts" says nothing new beside "only with the saw".
		if chosen and one.kind == chosen[0].kind:
			continue
		one.pay = roundi(line.pay * random.randf_range(0.22, 0.34) / 50.0) * 50
		chosen.append(one)
	return chosen


## Something small in the yard of one of the targets.
static func _neighbour(targets: Array, random: RandomNumberGenerator) -> Dictionary:
	var one_of: Array = targets[random.randi_range(0, targets.size() - 1)]
	var yard := VillageLayout.lot_at(Vector2(one_of[1], one_of[2]))
	var there: Array = []
	for kind: String in NEAR:
		for at in VillageLayout.places(kind):
			if kind != one_of[0] and yard.has_point(at):
				there.append([kind, at.x, at.y])
	if there.is_empty():
		return {}
	var one: Array = there[random.randi_range(0, there.size() - 1)]
	return {"kind": &"down", "need": 0.5, "targets": [one], "text": "Заодно %s" % NEAR[one[0]]}


## Whether that modification does the work by itself and in good time.
static func _is_fit_for(mod: StringName, kinds: Array) -> bool:
	if not NOT_ALONE.has(mod):
		return true
	var slow: Array = NOT_ALONE[mod]
	return not slow.is_empty() and not kinds.any(func(kind: String) -> bool: return kind in slow)


## With a single tool out of those that are there, or even with one of its modifications.
static func _by_one_tool(work: Dictionary, had: Array, random: RandomNumberGenerator) -> Dictionary:
	var ways: Array[Dictionary] = []
	for mod in Mods.ALL:
		if String(mod.id) in had and mod.tool in work.tools and _is_fit_for(mod.id, work.kinds):
			ways.append({"kind": &"only", "mod": mod.id, "text": "Только «%s»" % mod.title})
	if ways.is_empty():
		for tool: StringName in work.tools:
			if String(tool) in had:
				var words := "Только %s" % ToolCards.of(tool).by
				ways.append({"kind": &"only", "tool": tool, "text": words})
	return ways[random.randi_range(0, ways.size() - 1)] if ways else {}
