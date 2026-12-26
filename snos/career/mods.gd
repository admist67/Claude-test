class_name Mods
extends RefCounted
## Modifications of the tools: two for each, and each makes the tool work another way instead of
## only harder. They are bought in the brigade and go along into the open game, too. Any that is
## there can be fitted at any time, one at once, or none.

const ICON := "res://ui/icons/mods/%s.svg"
const PICTURE := "res://ui/cards/mods/%s.webp"
## `line` tells it in the shop, `hint` when it is taken in the game. An `id` is also in the saved
## progress: never change one that was released.
const ALL: Array[Dictionary] = [
	{
		"id": &"heavy",
		"tool": &"hammer",
		"title": "Тяжёлый замах",
		"line":
		"Держите кнопку: чем дольше замах, тем шире пролом. Короткое касание бьёт как обычно.",
		"hint": "Держите кнопку, чтобы замахнуться, и отпустите",
		"price": 1200,
	},
	{
		"id": &"maul",
		"tool": &"hammer",
		"title": "Колун",
		"line": "Раскалывает бревно, доску или столб вдоль с одного удара. Кирпич почти не берёт.",
		"hint": "Бейте по дереву: колется вдоль, целиком",
		"price": 1500,
	},
	{
		"id": &"sticky",
		"tool": &"charge",
		"title": "Липучка",
		"line":
		"Заряд летит до 20 метров и прилипает там, куда попал: к крыше, к трубе, к верху башни.",
		"hint": "Бросайте заряды издалека: прилипнут, куда попали",
		"price": 1800,
	},
	{
		"id": &"shaped",
		"tool": &"charge",
		"title": "Направленный",
		"line":
		"Бьёт вперёд узкой струёй: по дыре в каждой стене на её пути. Вокруг почти всё цело.",
		"hint": "Струя бьёт вглубь стены: ставьте напротив опоры",
		"price": 2200,
	},
	{
		"id": &"grape",
		"tool": &"cannon",
		"title": "Картечь",
		"line": "Сноп мелких ядер: вблизи разносит заборы, окна и доски, кирпич только щербит.",
		"hint": "Стреляйте вблизи: сноп расходится",
		"price": 2000,
	},
	{
		"id": &"chainshot",
		"tool": &"cannon",
		"title": "Книппель",
		"line": "Два ядра на цепи. Летят, вращаясь, и косят столбы, заборы и деревья полосой.",
		"hint": "Цепь косит полосой: цельтесь в ряд столбов",
		"price": 2600,
	},
	{
		"id": &"salvo",
		"tool": &"rocket",
		"title": "Залп",
		"line": "Четыре малые ракеты расходятся и бьют в четыре места сразу.",
		"hint": "Четыре ракеты разом: чем дальше, тем шире",
		"price": 3800,
	},
	{
		"id": &"tandem",
		"tool": &"rocket",
		"title": "Бронебойная",
		"line": "Пробивает первую стену и взрывается уже внутри. Дом раздувает изнутри.",
		"hint": "Цельтесь в стену: взорвётся в комнате за ней",
		"price": 3400,
	},
	{
		"id": &"diamond",
		"tool": &"saw",
		"title": "Алмазная цепь",
		"line": "Режет кирпич, бетон и шифер ровно, как масло. Дерево берёт хуже обычной.",
		"hint": "Режьте кирпич и бетон, вода остудит цепь",
		"price": 2400,
	},
	{
		"id": &"pole",
		"tool": &"saw",
		"title": "Высоторез",
		"line": "Пила на штанге: с земли достаёт до стропил, проводов и веток за пять метров.",
		"hint": "Достаёт на пять метров: пилите стропила с земли",
		"price": 1600,
	},
	{
		"id": &"wedge",
		"tool": &"breaker",
		"title": "Гидроклин",
		"line": "Распирает изнутри: подержите две секунды, и столб или балка треснет целиком.",
		"hint": "Держите на одном месте, пока не треснет",
		"price": 2600,
	},
	{
		"id": &"vibro",
		"tool": &"breaker",
		"title": "Вибратор",
		"line":
		"Трясёт стену на два метра вокруг. Сперва ничего, потом слабые места сыплются разом.",
		"hint": "Прижмите к стене и держите: трясётся всё вокруг",
		"price": 2200,
	},
	{
		"id": &"twin",
		"tool": &"winch",
		"title": "Два крюка",
		"line": "Первый крюк в одно, второй в другое, и трос стягивает их друг к другу.",
		"hint": "Стреляйте дважды: трос стянет обе вещи",
		"price": 2400,
	},
	{
		"id": &"climb",
		"tool": &"winch",
		"title": "Подъёмник",
		"line": "Трос тянет вас самих: на крышу, на башню, на стрелу крана.",
		"hint": "Цельтесь выше: трос поднимет, прыжок отпустит",
		"price": 2000,
	},
	{
		"id": &"row",
		"tool": &"beacon",
		"title": "Ковёр",
		"line": "Три бомбы в ряд: первая на дым, остальные дальше, туда, куда бросали.",
		"hint": "Бомбы лягут в ряд, по направлению броска",
		"price": 5000,
	},
	{
		"id": &"iron",
		"tool": &"beacon",
		"title": "Чугунная баба",
		"line":
		"Вместо бомбы падают пять тонн чугуна. Взрыва нет, зато прошибает все этажи до земли.",
		"hint": "Упадёт пять тонн чугуна: отойдите от дыма",
		"price": 4500,
	},
	{
		"id": &"guided",
		"tool": &"disc",
		"title": "На поводке",
		"line": "Пока держите кнопку, диск сворачивает туда, куда вы смотрите. Хоть за угол.",
		"hint": "Держите кнопку и ведите диск взглядом",
		"price": 2000,
	},
	{
		"id": &"blasting",
		"tool": &"disc",
		"title": "Диск с зарядом",
		"line": "Режет, застревает и через секунду взрывается.",
		"hint": "Застрял — через секунду взорвётся",
		"price": 2400,
	},
	{
		"id": &"rolling",
		"tool": &"barrel",
		"title": "Катится сама",
		"line":
		"Толкаете, и бочка катится сама: сносит заборы и взрывается о первую прочную стену.",
		"hint": "Толкните к дому: заборы ей нипочём",
		"price": 2600,
	},
	{
		"id": &"gravel",
		"tool": &"barrel",
		"title": "Со щебнем",
		"line": "Взрыв разбрасывает щебень и сечёт всё деревянное и стеклянное далеко вокруг.",
		"hint": "Щебень летит далеко: отойдите за угол",
		"price": 3000,
	},
]

## Something that is not bought yet and may be tried now, a tool or a modification.
static var trial := &""

## Tool -> what is fitted to it.
static var _fitted: Dictionary[StringName, StringName] = {}
## What is on trial is in its tool now. What was fitted there before is still in _fitted.
static var _tries := false


## Empty for an id that is none.
static func of(id: StringName) -> Dictionary:
	for one in ALL:
		if one.id == id:
			return one
	return {}


static func of_tool(tool: StringName) -> Array[Dictionary]:
	return ALL.filter(func(one: Dictionary) -> bool: return one.tool == tool)


## Those that can be fitted now, in the order of the list.
static func along(tool: StringName) -> Array[StringName]:
	var list: Array[StringName] = []
	for one in of_tool(tool):
		if Career.owns(one.id) or one.id == trial:
			list.append(one.id)
	return list


## What the tool works with, or nothing.
static func fitted(tool: StringName) -> StringName:
	if _tries and _is_on_trial(tool):
		return trial
	var id: StringName = _fitted.get(tool, &"")
	return id if id in along(tool) else &""


## An empty id takes the modification off.
static func fit(tool: StringName, id: StringName) -> void:
	if _is_on_trial(tool):
		_tries = id == trial and not Career.owns(id)
		if _tries:
			return
	_fitted[tool] = id


static func _is_on_trial(tool: StringName) -> bool:
	return trial != &"" and of(trial).get("tool", &"") == tool


static func icon(id: StringName) -> Texture2D:
	var path := ICON % id
	return load(path if ResourceLoader.exists(path) else ToolCards.ICON % of(id).tool)


static func picture(id: StringName) -> Texture2D:
	var path := PICTURE % id
	return load(path if ResourceLoader.exists(path) else ToolCards.PICTURE % of(id).tool)


## For the file of the brigade.
static func to_save() -> Dictionary:
	var saved := {}
	for tool in _fitted:
		saved[String(tool)] = String(_fitted[tool])
	return saved


static func take_saved(saved: Variant) -> void:
	_fitted.clear()
	if saved is Dictionary:
		for tool: Variant in saved:
			if tool is String and saved[tool] is String:
				_fitted[StringName(tool)] = StringName(saved[tool])
