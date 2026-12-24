class_name Plates
extends RefCounted
## Shapes that a StyleBox cannot do: pictures with the cut corner and drawn plans.

const GRID := 34.0


## A rectangle whose lower right corner is cut off.
static func outline(box: Rect2, cut: float) -> PackedVector2Array:
	return PackedVector2Array(
		[
			box.position,
			Vector2(box.end.x, box.position.y),
			Vector2(box.end.x, box.end.y - cut),
			Vector2(box.end.x - cut, box.end.y),
			Vector2(box.position.x, box.end.y),
		]
	)


static func fill(on: CanvasItem, box: Rect2, cut: float, color: Color) -> void:
	on.draw_colored_polygon(outline(box, cut), color)


static func line(on: CanvasItem, box: Rect2, cut: float, color: Color, width: float) -> void:
	var points := outline(box.grow(-width * 0.5), cut)
	points.append(points[0])
	points.append(points[1])
	on.draw_polyline(points, color, width)


## Fills the plate with the middle of the picture, whatever its shape.
static func picture(
	on: CanvasItem, box: Rect2, cut: float, image: Texture2D, light := Color.WHITE
) -> void:
	var scale := maxf(box.size.x / image.get_width(), box.size.y / image.get_height())
	var share := box.size / (image.get_size() * scale)
	var points := outline(box, cut)
	var places := PackedVector2Array()
	for point in points:
		places.append(
			((point - box.position) / box.size - Vector2.ONE * 0.5) * share + Vector2.ONE * 0.5
		)
	on.draw_polygon(points, PackedColorArray([light]), places, image)


## Instead of a missing picture: a plan of the place with what is to go crossed out. Every map gets
## another one, always the same for the same `seed`.
static func plan(on: CanvasItem, box: Rect2, cut: float, seed: int, light := Color.WHITE) -> void:
	fill(on, box, cut, Look.SOOT * light)
	var thin := Color(Look.BONE, 0.07) * light
	for i in range(1, int(box.size.x / GRID) + 1):
		var x := box.position.x + i * GRID
		var short := maxf(x - (box.end.x - cut), 0.0)
		on.draw_line(Vector2(x, box.position.y), Vector2(x, box.end.y - short), thin, 1.0)
	for i in range(1, int(box.size.y / GRID) + 1):
		var y := box.position.y + i * GRID
		on.draw_line(Vector2(box.position.x, y), Vector2(box.end.x, y), thin, 1.0)
	var random := RandomNumberGenerator.new()
	random.seed = seed
	var pen := Color(Look.BONE, 0.45) * light
	var count := 4
	for i in count:
		var room := box.size.x / count
		var size := Vector2(
			random.randf_range(0.5, 0.78) * room, random.randf_range(0.2, 0.36) * box.size.y
		)
		var at := (
			box.position
			+ Vector2((i + 0.5) * room - size.x * 0.5, (0.12 if i % 2 else 0.3) * box.size.y)
		)
		var house := Rect2(at, size)
		on.draw_rect(house, pen, false, 2.0)
		if i != 1:
			var red := Color(Look.ORANGE, 0.9) * light
			on.draw_line(house.position, house.end, red, 3.0)
			on.draw_line(Vector2(house.end.x, at.y), Vector2(at.x, house.end.y), red, 3.0)


## Slanting stripes, the sign of something being taken down.
static func hatch(on: CanvasItem, box: Rect2, step: float, width: float, color: Color) -> void:
	var x := box.position.x - box.size.y
	while x < box.end.x:
		var from := Vector2(x, box.end.y)
		var to := Vector2(x + box.size.y, box.position.y)
		if from.x < box.position.x:
			from = Vector2(box.position.x, box.end.y - (box.position.x - x))
		if to.x > box.end.x:
			to = Vector2(box.end.x, box.position.y + (to.x - box.end.x))
		on.draw_line(from, to, color, width)
		x += step
