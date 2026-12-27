class_name Finds
extends RefCounted
## Things that are hidden in the houses of the orders. Whoever gets one out in one piece has it for
## good: it stands in the yard of the base from then on. How it lies in its house and what it
## stands: see Find.

## `house` is its building as in the orders, always one of an order that brings the building back when
## it is done once more. `at` is its foot in the space of that building, `turn` in degrees, `lean` how
## far it leans back. A `big` one is lifted by a crane: there must be nothing over it. `hint` tells
## where it is, for the pages; `she` which words go with its title.
const LIST: Array[Dictionary] = [
	{
		"id": &"samovar",
		"title": "Самовар",
		"map": &"village",
		"house": ["izba", -13.2, 13.6],
		"at": Vector3(-0.9, 0.5, -1.2),
		"turn": 200.0,
		"hint": "Соседка уверяет: в избе под снос, возле печи, остался самовар.",
		"line": "Вскипел с первого раза. Чай теперь только из него.",
	},
	{
		"id": &"radio",
		"title": "Радиола",
		"she": true,
		"map": &"village",
		"house": ["two_storey", 18.5, -35.2],
		"at": Vector3(-2.5, 3.5, 0.4),
		"turn": 0.0,
		"hint": "На втором этаже каменного дома играла радиола. Музыка стихла, радиола нет.",
		"line": "Ловит одну станцию, зато всегда одну и ту же.",
	},
	{
		"id": &"motorbike",
		"title": "Мотоцикл с коляской",
		"map": &"village",
		"house": ["barn", -18.7, -73.1],
		"at": Vector3(-2.0, 0.004, 0.9),
		"turn": 60.0,
		"big": true,
		"hint": "В амбаре стоит мотоцикл. Ключ в замке, крану мешает только крыша.",
		"line": "В коляске нашли карту области и два бутерброда.",
	},
	{
		"id": &"cat",
		"title": "Глиняный кот",
		"map": &"factory",
		"house": ["checkpoint", -7.7, 35.0],
		"at": Vector3(-1.0, 0.822, 1.25),
		"turn": 20.0,
		"hint": "На проходной, прямо на столе, дежурил кот. Глиняный, зато без выходных.",
		"line": "Обожжён в печи вместе с кирпичом. Смотрит строго.",
	},
	{
		"id": &"trolley",
		"title": "Вагонетка",
		"she": true,
		"map": &"factory",
		"house": ["kiln_hall", 16.0, -23.1],
		"at": Vector3(-5.5, 0.145, 1.7),
		"turn": 0.0,
		"big": true,
		"hint": "В печном цехе напротив ворот осталась вагонетка с последним кирпичом.",
		"line": "Последняя партия. Кирпич отличный, хоть сейчас на стройку.",
	},
	{
		"id": &"typewriter",
		"title": "Печатная машинка",
		"she": true,
		"map": &"factory",
		"house": ["office", -17.0, 17.1],
		"at": Vector3(3.4, 7.302, 1.65),
		"turn": 170.0,
		"hint": "Все приказы печатали на третьем этаже конторы, на одной машинке.",
		"line": "Западает только буква «Ы». Обходимся без неё.",
	},
	{
		"id": &"guitar",
		"title": "Гитара",
		"she": true,
		"map": &"site",
		"house": ["hut_green", 11.7, 36.7],
		"at": Vector3(2.66, 0.377, 0.35),
		"turn": -90.0,
		"lean": 10.0,
		"hint": "В зелёной бытовке по вечерам играли на гитаре.",
		"line": "Пять струн из шести. На три аккорда хватает.",
	},
	{
		"id": &"capsule",
		"title": "Капсула времени",
		"she": true,
		"map": &"site",
		"house": ["site_wing", 33.5, -12.1],
		"at": Vector3(-0.2, 0.301, -3.65),
		"turn": 8.0,
		"hint": "Под лестницей кирпичной секции лежит капсула для потомков. Потомки пришли.",
		"line": "Внутри письмо: «Дом сдадим к Новому году». Год не указан.",
	},
	{
		"id": &"boat",
		"title": "Лодка с крыши",
		"she": true,
		"map": &"site",
		"house": ["site_tower", -16.2, -24.3],
		"at": Vector3(-5.5, 24.121, 1.8),
		"turn": 20.0,
		"big": true,
		"hint": "На крыше высотки лежит лодка. Как она туда попала, не спрашивайте.",
		"line": "До реки двенадцать километров. До крыши было восемь этажей.",
	},
]

const WHOLE := "res://career/finds/finds.glb"
const BROKEN := "res://career/finds/broken.glb"

static var _found: Array[StringName] = []


static func of(id: StringName) -> Dictionary:
	for find in LIST:
		if find.id == id:
			return find
	return {}


static func has(id: StringName) -> bool:
	return id in _found


static func count() -> int:
	return _found.size()


## Got out in one piece: written down at once, whatever becomes of the order.
static func take(id: StringName) -> void:
	if of(id).is_empty() or has(id):
		return
	_found.append(id)
	Career.save()


## Those that still wait on a map.
static func waiting(map: StringName) -> Array[Dictionary]:
	return LIST.filter(func(find: Dictionary) -> bool: return find.map == map and not has(find.id))


## What still waits in a building that this order is about, or nothing.
static func behind(order: Order) -> Dictionary:
	for find in waiting(order.map) if order.side == "" else []:
		if find.house in order.targets:
			return find
	return {}


## The order that is about its building.
static func order_of(find: Dictionary) -> Order:
	for order in Career.orders():
		if order.map == find.map and find.house in order.targets:
			return order
	return null


## A dressed copy with its foot at the origin and its front to +Z. Belongs to whoever asked for it.
static func model(id: StringName) -> Node3D:
	return _pick(WHOLE, func(part: Node) -> bool: return part.name == id)


## The pieces it falls into, each a child in the place where it was in the whole one.
static func pieces(id: StringName) -> Node3D:
	return _pick(BROKEN, func(part: Node) -> bool: return part.name.begins_with(id + "_"))


static func _pick(path: String, wanted: Callable) -> Node3D:
	var all: Node3D = (load(path) as PackedScene).instantiate()
	for part in all.get_children():
		if not wanted.call(part):
			part.free()
	SurfaceLibrary.dress(all)
	return all


static func to_save() -> Array:
	return _found.map(func(id: StringName) -> String: return String(id))


## What makes no sense is left out.
static func take_saved(saved: Variant) -> void:
	_found.clear()
	for id: Variant in saved if saved is Array else []:
		if id is String and of(StringName(id)) and not has(StringName(id)):
			_found.append(StringName(id))
