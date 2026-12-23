class_name YardMap
extends RefCounted
## Where the ground is trodden or dug, and where something already stands. The ground shader takes
## the picture, the grass asks it where to grow.

const CELL := 0.4

var area: Rect2
var _image: Image
var _taken: PackedByteArray
var _size: Vector2i


func _init(map_area: Rect2) -> void:
	area = map_area
	_size = Vector2i((area.size / CELL).ceil())
	area.size = Vector2(_size) * CELL
	_image = Image.create_empty(_size.x, _size.y, false, Image.FORMAT_RGB8)
	_taken.resize(_size.x * _size.y)


## Trodden earth along a line.
func path(from: Vector2, to: Vector2, width: float, bare := 0.85) -> void:
	var box := Rect2(from, Vector2.ZERO).expand(to).grow(width)
	for cell in _cells(box):
		var at := area.position + (Vector2(cell) + Vector2(0.5, 0.5)) * CELL
		var near := Geometry2D.get_closest_point_to_segment(at, from, to).distance_to(at)
		var amount := bare * (1.0 - smoothstep(width * 0.35, width, near))
		if amount > 0.0:
			var color := _image.get_pixelv(cell)
			color.r = maxf(color.r, amount)
			_image.set_pixelv(cell, color)


## A dug garden bed.
func dig(box: Rect2) -> void:
	for cell in _cells(box):
		var color := _image.get_pixelv(cell)
		color.g = 1.0
		_image.set_pixelv(cell, color)


## Nothing grows where a building stands.
func take(box: AABB) -> void:
	for cell in _cells(Rect2(box.position.x, box.position.z, box.size.x, box.size.z)):
		_taken[cell.y * _size.x + cell.x] = 1


func grows_at(at: Vector2) -> bool:
	var cell := Vector2i(((at - area.position) / CELL).floor())
	if cell.x < 0 or cell.y < 0 or cell.x >= _size.x or cell.y >= _size.y:
		return true
	if _taken[cell.y * _size.x + cell.x]:
		return false
	var color := _image.get_pixelv(cell)
	return color.r < 0.3 and color.g < 0.3


func show_on(ground: ShaderMaterial) -> void:
	ground.set_shader_parameter("yard_map", ImageTexture.create_from_image(_image))
	ground.set_shader_parameter(
		"yard_area", Vector4(area.position.x, area.position.y, area.size.x, area.size.y)
	)


func _cells(box: Rect2) -> Array[Vector2i]:
	var from := Vector2i(((box.position - area.position) / CELL).floor()).max(Vector2i.ZERO)
	var to := Vector2i(((box.end - area.position) / CELL).ceil()).min(_size)
	var list: Array[Vector2i] = []
	for y in range(from.y, to.y):
		for x in range(from.x, to.x):
			list.append(Vector2i(x, y))
	return list
