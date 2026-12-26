class_name Digger
extends RefCounted
## The brigade's own excavator: a wreck that is mended part by part. How it looks: DiggerModel.

## `order` is the one that brings the part, or &"" for what is still to come.
const PARTS: Array[Dictionary] = [
	{
		"id": &"engine",
		"title": "Двигатель",
		"line": "Лежал в сарае под башней. Почистили, и он завёлся.",
		"order": &"tower",
	},
	{
		"id": &"track",
		"title": "Гусеница",
		"line": "Слетела и лежит рядом. Нужны новые пальцы, такие точат на заводе.",
		"order": &"",
	},
	{
		"id": &"boom",
		"title": "Стрела",
		"line": "Шланги порваны, масло вытекло. Похожие видели на большой стройке.",
		"order": &"",
	},
	{
		"id": &"bucket",
		"title": "Ковш",
		"line": "Зубья стёрлись, дно прогорело. Хороший ковш ещё поискать.",
		"order": &"",
	},
]


static func parts() -> Array[Dictionary]:
	return PARTS


static func has(id: StringName) -> bool:
	for part in PARTS:
		if part.id == id and part.order:
			var paper := Career.find(part.order)
			return paper != null and Career.is_done(paper)
	return false


static func mended() -> Array[StringName]:
	var list: Array[StringName] = []
	for part in PARTS:
		if has(part.id):
			list.append(part.id)
	return list


static func count() -> int:
	return mended().size()
