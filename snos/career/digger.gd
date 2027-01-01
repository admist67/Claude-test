class_name Digger
extends RefCounted
## The brigade's own excavator: a wreck that is mended part by part. How it looks: DiggerModel.

## `order` is the one that brings the part, `line` tells of it before and `mended` after that,
## `gives` what the machine can do with it.
const PARTS: Array[Dictionary] = [
	{
		"id": &"engine",
		"title": "Двигатель",
		"line": "Клапаны прогорели. Похожий мотор качал воду в башню Липовки.",
		"mended": "Лежал в сарае под башней. Почистили, и он завёлся.",
		"gives": "Машина заводится",
		"order": &"tower",
	},
	{
		"id": &"track",
		"title": "Гусеница",
		"line": "Слетела и лежит рядом. Такие же пальцы стоят в тележках козлового крана.",
		"mended": "Пальцы взяли из тележек козлового крана. Держит.",
		"gives": "Едет, таранит стены и бьёт стрелой с разворота",
		"order": &"gantry",
	},
	{
		"id": &"boom",
		"title": "Стрела",
		"line":
		"Шланги порваны, масло вытекло. У заводской трубы остался пресс с такими цилиндрами.",
		"mended": "Цилиндры и шланги сняли с заводского пресса. Подошли, будто тут и были.",
		"gives": "Бьёт туда, куда вы смотрите",
		"order": &"stack",
	},
	{
		"id": &"bucket",
		"title": "Ковш",
		"line": "Зубья стёрлись, дно прогорело. На стройке ржавеет такая же машина.",
		"mended": "Сняли с собрата на стройке. Зубья как новые.",
		"gives": "Удар вдвое сильнее и шире",
		"order": &"donor",
	},
	{
		"id": &"blade",
		"title": "Отвал",
		"line": "Впереди голая рама. Из противовеса башенного крана выйдет толстая плита.",
		"mended": "Вырезали из противовеса башенного крана. Таким и стену сдвинешь.",
		"gives": "Таран вдвое сильнее, завалы сгребает с дороги",
		"order": &"crane",
	},
]


static func parts() -> Array[Dictionary]:
	return PARTS


## The part that came home last, or nothing.
static func newest() -> Dictionary:
	var last := {}
	for order in Career.done():
		var part := part_from(order)
		if part:
			last = part
	return last


static func names() -> Array[StringName]:
	var list: Array[StringName] = []
	for part in PARTS:
		list.append(part.id)
	return list


static func has(id: StringName) -> bool:
	for part in PARTS:
		if part.id == id:
			return Career.is_done(Career.find(part.order))
	return false


static func mended() -> Array[StringName]:
	var list: Array[StringName] = []
	for part in PARTS:
		if has(part.id):
			list.append(part.id)
	return list


static func count() -> int:
	return mended().size()


static func is_whole() -> bool:
	return count() == PARTS.size()


## It can come along to an order.
static func drives() -> bool:
	return has(&"engine") and has(&"track")


## The part to get next, or nothing.
static func next_part() -> Dictionary:
	for part in PARTS:
		if not has(part.id):
			return part
	return {}


## The part that this order brings, or nothing.
static func part_from(order: Order) -> Dictionary:
	for part in PARTS:
		if part.order == order.id:
			return part
	return {}
