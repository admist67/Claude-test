class_name District
extends RefCounted
## A place with orders of the brigade: Lipovka, the brickworks, the building site. The numbers of
## the orders go on from one to the next. A place opens when the big one before it lies.

const PICTURES := "res://career/pictures/plan_%s.webp"

static var _all: Array[District] = []

## MapCard.id.
var map := &""
## On its tab.
var title := ""
## When every order there is done.
var done_words := ""
## The order that opens it, or &"" for the first one.
var after := &""
var orders: Array[Order] = []
## Of the picture from the air: z and x of its middle, and how much of the world it shows. `fit`
## are the metres that always fit in, whatever the shape: along z and across it.
var middle := Vector2.ZERO
var shot := Vector2(150, 125)
var fit := Vector2(128, 68)


static func all() -> Array[District]:
	if _all.is_empty():
		_add(VillageOrders.PLACE, VillageOrders.LIST)
		_add(FactoryOrders.PLACE, FactoryOrders.LIST)
		_add(SiteOrders.PLACE, SiteOrders.LIST)
	return _all


static func _add(place: Dictionary, lines: Array[Dictionary]) -> void:
	var made := District.new()
	for key: String in place:
		made.set(key, place[key])
	var first := 1
	for other in _all:
		first += other.orders.size()
	for i in lines.size():
		made.orders.append(Order.new(lines[i], made.map, first + i))
	_all.append(made)


## The one with this map; the village for all others.
static func of(on_map: StringName) -> District:
	for one in all():
		if one.map == on_map:
			return one
	return all()[0]


## Where the brigade works now: the place of the next order, or the last one.
static func now() -> District:
	var next := Career.next()
	return of(next.map) if next else all()[-1]


func is_open() -> bool:
	return after == &"" or Career.is_done(Career.find(after))


func done_count() -> int:
	return orders.filter(Career.is_done).size()


func is_done() -> bool:
	return done_count() == orders.size()


## How many bonuses the brigade has here, and how many there are; what is paid one by one has none.
func bonuses() -> Vector2i:
	var extra := Vector2i.ZERO
	for one in orders:
		if one.each:
			continue
		extra.y += one.bonuses.size()
		for i in one.bonuses.size():
			extra.x += int(Career.has_bonus(one, i))
	return extra


## The village from the air, or another place.
func picture() -> Texture2D:
	var path := PICTURES % map
	return load(path) if ResourceLoader.exists(path) else null
