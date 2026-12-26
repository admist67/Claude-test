class_name Rubble
extends RefCounted
## Debris that lies still, listed by squares of the map: on a village street it is quicker to look
## under your feet than through every brick there is.

const SQUARE := 3.0

var _squares: Dictionary[Vector2i, Dictionary] = {}


func add(debris: Debris) -> void:
	debris.squares = _squares_of(debris.footprint)
	for square in _each(debris.squares):
		if not _squares.has(square):
			_squares[square] = {}
		_squares[square][debris] = true


func remove(debris: Debris) -> void:
	for square in _each(debris.squares):
		if _squares.has(square):
			_squares[square].erase(debris)
	debris.squares = Rect2i()


func clear() -> void:
	_squares.clear()


## Everything that leans on a building inside the box.
func leaning_in(box: AABB) -> Array[Debris]:
	var found: Array[Debris] = []
	for square in _each(_squares_of(box)):
		for debris: Debris in _squares.get(square, {}):
			if debris.on_building and box.intersects(debris.footprint.grow(0.06)):
				found.append(debris)
	return found


## The smallest single pieces: those can go when there is no room for new ones.
func least(count: int) -> Array[Debris]:
	var singles: Dictionary[Debris, bool] = {}
	for square in _squares:
		for debris: Debris in _squares[square]:
			if debris.shards.size() == 1:
				singles[debris] = true
	var sorted := singles.keys()
	# What still hangs on by a nail goes last: everybody would see that.
	sorted.sort_custom(
		func(a: Debris, b: Debris) -> bool:
			return a.volume + a.nails.size() < b.volume + b.nails.size()
	)
	return sorted.slice(0, count)


func _squares_of(box: AABB) -> Rect2i:
	var from := Vector2i((Vector2(box.position.x, box.position.z) / SQUARE).floor())
	var to := Vector2i((Vector2(box.end.x, box.end.z) / SQUARE).floor())
	return Rect2i(from, to - from + Vector2i.ONE)


func _each(squares: Rect2i) -> Array[Vector2i]:
	var list: Array[Vector2i] = []
	for x in range(squares.position.x, squares.end.x):
		for y in range(squares.position.y, squares.end.y):
			list.append(Vector2i(x, y))
	return list
