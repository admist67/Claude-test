class_name Digger
extends RefCounted
## The brigade's own excavator: a wreck that is mended part by part. How it looks: DiggerModel.

## `order` is the one that brings the part, `line` tells of it before and `mended` after that.
const PARTS: Array[Dictionary] = [
	{
		"id": &"engine",
		"title": "Двигатель",
		"line": "Клапаны прогорели. Похожий мотор качал воду в башню Липовки.",
		"mended": "Лежал в сарае под башней. Почистили, и он завёлся.",
		"order": &"tower",
	},
	{
		"id": &"track",
		"title": "Гусеница",
		"line": "Слетела и лежит рядом. Нужны новые пальцы, такие точат на заводе.",
		"mended": "Пальцы выточили из болтов заводской трубы. Держит.",
		"order": &"stack",
	},
	{
		"id": &"bucket",
		"title": "Ковш",
		"line": "Зубья стёрлись, дно прогорело. На стройке ржавеет такая же машина.",
		"mended": "Сняли с собрата на стройке. Зубья как новые.",
		"order": &"donor",
	},
	{
		"id": &"boom",
		"title": "Стрела",
		"line": "Шланги порваны, масло вытекло. Такие цилиндры есть на башенном кране.",
		"mended": "Цилиндры от башенного крана подошли, будто тут и были.",
		"order": &"crane",
	},
]


static func parts() -> Array[Dictionary]:
	return PARTS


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


## The part that this order brings, or nothing.
static func part_from(order: Order) -> Dictionary:
	for part in PARTS:
		if part.order == order.id:
			return part
	return {}
