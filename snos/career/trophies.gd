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
	{
		"order": &"gatehouse",
		"title": "Турникет",
		"line": "Пропуск он больше не спрашивает. Крутится просто так.",
	},
	{
		"order": &"silos",
		"title": "Заслонка силоса",
		"line": "Цемент схватился в ней насмерть лет двадцать назад.",
	},
	{
		"order": &"gantry",
		"title": "Крюк крана",
		"line": "Поднимал пять тонн. Теперь на нём висит бригадный чайник.",
	},
	{
		"order": &"fuel",
		"title": "Знак «Не курить»",
		"line": "Единственное, что на складе не загорелось.",
	},
	{
		"order": &"kiln",
		"title": "Первый кирпич",
		"line": "На нём клеймо завода и отпечаток чьего-то пальца.",
	},
	{
		"order": &"office",
		"title": "Табель бригады",
		"line": "Все на работе, все вовремя. Кто это писал, неизвестно.",
	},
	{
		"order": &"stack",
		"title": "Маячок с трубы",
		"line": "Светил самолётам. Сняли, протёрли, снова мигает.",
	},
	{
		"order": &"works",
		"title": "Заводской гудок",
		"line": "Гудит на обед. Соседи уже привыкли.",
	},
	{
		"order": &"huts",
		"title": "Умывальник",
		"line": "Висел на бытовке. Вода в нём, говорят, та самая.",
	},
	{
		"order": &"scaffolds",
		"title": "Хомут от лесов",
		"line": "Один держал всю стену. Остальные сорок просто были рядом.",
	},
	{
		"order": &"wing",
		"title": "Мастерок",
		"line": "Воткнут в раствор на полпути. Обед затянулся.",
	},
	{
		"order": &"donor",
		"title": "Рычаг экскаватора",
		"line": "Набалдашник стёрт до блеска: машина работала честно.",
	},
	{
		"order": &"crane",
		"title": "Кабинный вентилятор",
		"line": "Дул на сорока метрах. Там и без него дуло.",
	},
	{
		"order": &"frame",
		"title": "Каска",
		"line": "Нашлась под последней плитой. Целая, ждёт новую голову.",
	},
	{
		"order": &"highrise",
		"title": "Ключи от квартир",
		"line": "Семьдесят две квартиры. Двери так и не поставили.",
	},
	{
		"order": &"leftovers",
		"title": "Паспорт объекта",
		"line": "«Сдать до конца квартала». Сдали. Правда, иначе.",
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


## The one from this order.
static func from(order: Order) -> Dictionary:
	for trophy in LIST:
		if trophy.order == order.id:
			return trophy
	return {}


static func count() -> int:
	var sum := 0
	for trophy in LIST:
		sum += int(has(trophy.order))
	return sum
