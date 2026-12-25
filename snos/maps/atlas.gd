class_name Atlas
extends RefCounted
## All maps of the game in the order the menu shows them.

const CARDS: Array[String] = [
	"res://maps/village/card.tres",
	"res://maps/factory/card.tres",
	"res://maps/site/card.tres",
	"res://maps/test_ground/card.tres",
]


static func cards() -> Array[MapCard]:
	var list: Array[MapCard] = []
	for path in CARDS:
		list.append(load(path))
	return list
