class_name TrackPlan
extends RefCounted
## Ruts that lorries have left, painted at load time for site_ground.gdshader: red is how deep, green
## and blue which way the wheels went.

const CELL := 0.125
const CHANNELS := 4
const STEP := 0.1  # metres between two stamps of a wheel
const EDGE := 0.14  # metres in which a rut gets shallow

var _area: Rect2
var _size: Vector2i
var _cells: PackedByteArray


func _init(area: Rect2) -> void:
	_area = area
	_size = Vector2i((area.size / CELL).ceil())
	_cells.resize(_size.x * _size.y * CHANNELS)


## A lorry that went through these points; wheels `gauge` apart and `wide` metres wide.
func drive(points: Array, gauge: float, wide: float, deep: float) -> void:
	var curve := Curve2D.new()
	for i in points.size():
		var before: Vector2 = points[maxi(i - 1, 0)]
		var after: Vector2 = points[mini(i + 1, points.size() - 1)]
		var pull := (after - before) / 6.0
		curve.add_point(points[i], -pull, pull)
	var length := curve.get_baked_length()
	var at := 0.0
	while at < length:
		var here := curve.sample_baked_with_rotation(at)
		for side: float in [-0.5, 0.5]:
			_stamp(here.origin + here.y * side * gauge, here.x, wide * 0.5, deep)
		at += STEP


func _stamp(at: Vector2, way: Vector2, reach: float, deep: float) -> void:
	var middle := (at - _area.position) / CELL
	var round_it := ceili((reach + EDGE) / CELL)
	for row in range(roundi(middle.y) - round_it, roundi(middle.y) + round_it + 1):
		for column in range(roundi(middle.x) - round_it, roundi(middle.x) + round_it + 1):
			if row < 0 or column < 0 or row >= _size.y or column >= _size.x:
				continue
			var away := (Vector2(column + 0.5, row + 0.5) - middle).length() * CELL
			var red := roundi(255.0 * deep * (1.0 - smoothstep(reach - EDGE, reach + EDGE, away)))
			var cell := (row * _size.x + column) * CHANNELS
			if red > _cells[cell]:
				_cells[cell] = red
				_cells[cell + 1] = roundi((way.x * 0.5 + 0.5) * 255.0)
				_cells[cell + 2] = roundi((way.y * 0.5 + 0.5) * 255.0)


func picture() -> ImageTexture:
	return ImageTexture.create_from_image(
		Image.create_from_data(_size.x, _size.y, false, Image.FORMAT_RGBA8, _cells)
	)
