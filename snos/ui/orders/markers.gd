class_name Markers
extends Control
## Points at what has to be done: a sign over the thing with the metres to it, or an arrow at the
## side of the screen if it is not in view.

const MOST := 4
## Nearer than this the thing is seen anyway.
const NEAR := 9.0
const FADES := 3.0
## What the thumbs and the plates leave free in the middle, from the edges of the screen.
const SIDES := 86.0
## A sign over something high stays under the plate of the order.
const UNDER := 218.0
const TOP := 190.0
const BOTTOM := 300.0
const SIZE := 17.0
const TALL := 26.0
const LABEL := Vector2(76, 32)
const LETTERS := 22
const GAP := 4.0


class Marker:
	extends Control
	var bonus := false
	var metres := -1:
		set(value):
			if metres != value:
				metres = value
				queue_redraw()
	## Which way the arrow looks; zero while the thing itself is in view.
	var way := Vector2.ZERO:
		set(value):
			if not way.is_equal_approx(value):
				way = value
				queue_redraw()
	## Its metres are written; not if those of a nearer thing are in the same place.
	var told := true:
		set(value):
			if told != value:
				told = value
				queue_redraw()

	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE

	func share() -> float:
		return 0.72 if bonus else 1.0

	## Where the metres stand: over a sign, on the inner side of an arrow.
	func label() -> Rect2:
		var small := share()
		var box := Rect2(-LABEL * 0.5 * small, LABEL * small)
		if way == Vector2.ZERO:
			box.position.y = (-TALL - GAP - LABEL.y) * small
		else:
			var free := Vector2(LABEL.x * 0.5 + 22.0, LABEL.y * 0.5 + 22.0) * small
			var out := minf(free.x / maxf(absf(way.x), 0.01), free.y / maxf(absf(way.y), 0.01))
			box.position -= way * out
		return box

	func _draw() -> void:
		var small := share()
		var color := Look.BONE if bonus else Look.ORANGE
		if way == Vector2.ZERO:  # stands on its tip over the thing
			_shape(
				[Vector2.ZERO, Vector2(-SIZE, -TALL) * small, Vector2(SIZE, -TALL) * small], color
			)
		else:
			var side := way.orthogonal() * SIZE * small
			_shape(
				[way * 16.0 * small, side - way * 12.0 * small, -side - way * 12.0 * small], color
			)
		if not told:
			return
		var box := label()
		draw_rect(box, Color(Look.INK, 0.74))
		var high := roundi(LETTERS * small)
		draw_string(
			Look.NOTE,
			box.position + Vector2(0, box.size.y * 0.5 + high * 0.36),
			"%d м" % metres,
			HORIZONTAL_ALIGNMENT_CENTER,
			box.size.x,
			high,
			Look.BONE
		)

	func _shape(points: Array[Vector2], color: Color) -> void:
		var line := PackedVector2Array(points)
		draw_colored_polygon(line, color)
		line.append(points[0])
		line.append(points[1])
		draw_polyline(line, Look.INK, 2.5, true)


var _goals := PackedVector3Array()
var _bonuses := PackedVector3Array()
var _markers: Array[Marker] = []


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	for i in MOST * 2:
		var marker := Marker.new()
		marker.bonus = i >= MOST
		marker.visible = false
		_markers.append(marker)
		add_child(marker)


func tell(goals: PackedVector3Array, bonuses: PackedVector3Array) -> void:
	_goals = goals
	_bonuses = bonuses


func _process(_delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera:
		_put(camera, _goals, 0)
		_put(camera, _bonuses, MOST)
		_keep_apart()


## Things in one line would write their metres over each other: only the nearest one does. Of
## arrows in one place the others are not even seen.
func _keep_apart() -> void:
	var taken: Array[Rect2] = []
	var arrows: Array[Vector2] = []
	for marker in _markers:
		if not marker.visible or marker.modulate.a <= 0.0:
			continue
		if marker.way:
			for other in arrows:
				if marker.position.distance_to(other) < SIZE:
					marker.visible = false
			if not marker.visible:
				continue
			arrows.append(marker.position)
		var box := marker.label()
		box.position += marker.position
		marker.told = not taken.any(func(other: Rect2) -> bool: return box.intersects(other))
		if marker.told:
			taken.append(box)


func _put(camera: Camera3D, points: PackedVector3Array, first: int) -> void:
	var from := camera.get_global_transform_interpolated().origin
	var near: Array[Vector3] = []
	near.assign(points)
	near.sort_custom(
		func(a: Vector3, b: Vector3) -> bool:
			return from.distance_squared_to(a) < from.distance_squared_to(b)
	)
	for i in MOST:
		var marker := _markers[first + i]
		marker.visible = i < near.size()
		if marker.visible:
			_show(marker, camera, from, near[i])


func _show(marker: Marker, camera: Camera3D, from: Vector3, at: Vector3) -> void:
	var metres := Vector2(at.x - from.x, at.z - from.z).length()
	var back := get_global_transform().affine_inverse()
	var spot := back * camera.unproject_position(at)
	var free := Rect2(SIDES, TOP, size.x - 2.0 * SIDES, size.y - TOP - BOTTOM)
	var behind := camera.is_position_behind(at)
	var seen := not behind and Rect2(Vector2.ZERO, size).grow(-24.0).has_point(spot)
	if seen:
		marker.way = Vector2.ZERO
		spot.y = maxf(spot.y, UNDER)
		marker.modulate.a = clampf((metres - NEAR) / FADES, 0.0, 1.0)
	else:
		var middle := free.get_center()
		var way := (middle - spot if behind else spot - middle).normalized()
		if behind:  # straight behind it is a turn to one side, not up or down
			way = Vector2(signf(way.x) if way.x else 1.0, clampf(way.y, -0.3, 0.3)).normalized()
		var half := free.size * 0.5
		spot = (
			middle
			+ way * minf(half.x / maxf(absf(way.x), 0.001), half.y / maxf(absf(way.y), 0.001))
		)
		marker.way = way.snappedf(0.02)
		marker.modulate.a = 1.0
	marker.position = spot
	marker.metres = roundi(metres)
