class_name GroundPlan
extends RefCounted
## What the yard is covered with, painted at load time in rectangles with soft edges for
## yard_ground.gdshader. The weeds ask it where they may grow.

enum { GRAVEL, TURF, STAIN, WATER }

const CELL := 0.5
const CHANNELS := 4
## No gravel, all turf, no stain, water only where the unevenness of the ground gathers it.
const FIELD := Color(0.0, 1.0, 0.5, 0.5)

var area: Rect2
var _size: Vector2i
var _cells: PackedByteArray
var _taken: PackedByteArray


func _init(map_area: Rect2) -> void:
	_size = Vector2i((map_area.size / CELL).ceil())
	area = Rect2(map_area.position, Vector2(_size) * CELL)
	var field := Image.create_empty(_size.x, _size.y, false, Image.FORMAT_RGBA8)
	field.fill(FIELD)
	_cells = field.get_data()
	_taken.resize(_size.x * _size.y)


## Brings one channel to a value inside the box, and less and less so up to `soft` metres from it.
func paint(channel: int, box: Rect2, soft: float, value: float) -> void:
	var cells := _covered(box.grow(soft))
	var to := value * 255.0
	for row in range(cells.position.y, cells.end.y):
		var z := area.position.y + (row + 0.5) * CELL
		var off := maxf(maxf(box.position.y - z, z - box.end.y), 0.0)
		for column in range(cells.position.x, cells.end.x):
			var x := area.position.x + (column + 0.5) * CELL
			var away := Vector2(maxf(maxf(box.position.x - x, x - box.end.x), 0.0), off).length()
			var weight := 1.0 - away / soft if away > 0.0 else 1.0
			if weight > 0.0:
				var at := (row * _size.x + column) * CHANNELS + channel
				_cells[at] = roundi(lerpf(_cells[at], to, weight))


## Nothing grows where something stands.
func take(box: Rect2) -> void:
	var cells := _covered(box)
	for row in range(cells.position.y, cells.end.y):
		for column in range(cells.position.x, cells.end.x):
			_taken[row * _size.x + column] = 1


func is_free(at: Vector2) -> bool:
	var cell := _cell(at)
	return cell < 0 or _taken[cell] == 0


## 0 … 1: how much turf there is.
func turf_at(at: Vector2) -> float:
	var cell := _cell(at)
	return 1.0 if cell < 0 else _cells[cell * CHANNELS + TURF] / 255.0


func picture() -> ImageTexture:
	return ImageTexture.create_from_image(
		Image.create_from_data(_size.x, _size.y, false, Image.FORMAT_RGBA8, _cells)
	)


func _cell(at: Vector2) -> int:
	var cell := Vector2i(((at - area.position) / CELL).floor())
	if cell.x < 0 or cell.y < 0 or cell.x >= _size.x or cell.y >= _size.y:
		return -1
	return cell.y * _size.x + cell.x


func _covered(box: Rect2) -> Rect2i:
	var from := Vector2i(((box.position - area.position) / CELL).floor()).max(Vector2i.ZERO)
	var to := Vector2i(((box.end - area.position) / CELL).ceil()).min(_size)
	return Rect2i(from, (to - from).max(Vector2i.ZERO))
