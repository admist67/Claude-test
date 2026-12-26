class_name Trophies
extends RefCounted
## What the brigade has brought home from every finished order. Stands in the yard of the base;
## where each one goes and how it looks is in BaseShelf.

## Lines have no more than 80 letters.
const LIST: Array[Dictionary] = [
	{
		"order": &"shed",
		"title": "Дверь сарая",
		"line": "Сарай уже лежал, а она всё ещё была закрыта на крючок.",
	},
	{
		"order": &"birches",
		"title": "Срез берёзы",
		"line": "Сорок одно кольцо. Спорили и пересчитывали три раза.",
	},
	{
		"order": &"izba",
		"title": "Наличник",
		"line": "Изба стояла криво, зато окно у неё было нарядное.",
	},
	{
		"order": &"tractor",
		"title": "Трактор",
		"line": "Приехал на тросе и теперь сторожит двор.",
	},
	{
		"order": &"fences",
		"title": "Красный штакетник",
		"line": "Шесть досок от самого весёлого забора на всю улицу.",
	},
	{
		"order": &"barn",
		"title": "Амбарный замок",
		"line": "Ключ так и не нашёлся. Обошлись без ключа.",
	},
	{
		"order": &"chain",
		"title": "Чугунная ванна",
		"line": "Съехала со второго этажа сама и почти не поцарапалась.",
	},
	{
		"order": &"tower",
		"title": "Вентиль башни",
		"line": "Воду перекрыли последней, когда башня уже лежала.",
	},
	{
		"order": &"houses",
		"title": "Номера Липовки",
		"line": "Улицы больше нет, а номера домов остались по порядку.",
	},
]


static func list() -> Array[Dictionary]:
	return LIST


static func has(order: StringName) -> bool:
	var paper := Career.find(order)
	return paper != null and Career.is_done(paper)


## All premiums of the order were won too: its number is on brass.
static func is_brass(order: StringName) -> bool:
	if not has(order):
		return false
	var paper := Career.find(order)
	for i in paper.bonuses.size():
		if not Career.has_bonus(paper, i):
			return false
	return true


static func count() -> int:
	var sum := 0
	for trophy in LIST:
		sum += int(has(trophy.order))
	return sum
