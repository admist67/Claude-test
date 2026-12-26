class_name Atlas
extends RefCounted
## All maps of the game in the order the menu shows them.

## MapCard.id of the yard of the brigade: a map to walk on, but none of the open game.
const BASE := &"base"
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


## The yard of the brigade: a place of its own, no map to choose in the open game.
static func base() -> MapCard:
	return load("res://maps/base/card.tres")
