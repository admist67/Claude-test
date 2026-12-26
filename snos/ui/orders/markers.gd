class_name Markers
extends Control
## Points at what has to be done. Every thing has a sign of its own over it, which stays there from
## whatever side one looks and is smaller the farther away it is; the nearest one in view tells the
## metres. Only if none is in view an arrow at the side shows the way to the nearest.

## Nearer than this nobody needs an arrow, and so near a sign lets the thing be seen through it.
const NEAR := 9.0
const CLOSE := 4.0
## A sign is whole up to the one distance and half as big from the other one on.
const SHRINKS := Vector2(14.0, 80.0)
const SMALL := 0.5
## What the thumbs and the plates leave free in the middle, from the edges of the screen.
const SIDES := 86.0
const TOP := 190.0
const BOTTOM := 250.0
## A sign over something high stays under the plate of the order.
const UNDER := 218.0
## Seconds without a sign in view before the arrow comes, and how fast it does.
const WAITS := 0.25
const FADES := 5.0
## The metres go over to another sign only if that is so much nearer.
const RATHER := 1.5
## A mark that has moved less than this between two looks is still the same one.
const SAME := 6.0
const SIZE := 17.0
const TALL := 26.0
const LABEL := Vector2(76, 32)
const LETTERS := 22
const GAP := 4.0

var _kinds: Array[Kind] = [Kind.new(false), Kind.new(true)]


## Stands on its tip over a thing.
class Sign:
	extends Control
	var at := Vector3.ZERO
	var metres := 0.0
	var seen := false
	var _color: Color
	var _share: float

	func _init(bonus: bool, spot: Vector3) -> void:
		at = spot
		_color = Look.BONE if bonus else Look.ORANGE
		_share = 0.72 if bonus else 1.0
		mouse_filter = MOUSE_FILTER_IGNORE

	func _draw() -> void:
		Markers.shape(
			self,
			[Vector2.ZERO, Vector2(-SIZE, -TALL) * _share, Vector2(SIZE, -TALL) * _share],
			_color
		)

	## How high it stands on the screen by now.
	func height() -> float:
		return TALL * _share * scale.y

	func follow(camera: Camera3D, back: Transform2D, room: Vector2) -> void:
		var from := camera.get_global_transform_interpolated().origin
		metres = Vector2(at.x - from.x, at.z - from.z).length()
		var spot := back * camera.unproject_position(at)
		seen = (
			not camera.is_position_behind(at)
			and Rect2(Vector2.ZERO, room).grow_individual(SIZE, 0, SIZE, 0).has_point(spot)
		)
		visible = seen
		if not seen:
			return
		position = Vector2(spot.x, maxf(spot.y, UNDER))
		var far := smoothstep(SHRINKS.x, SHRINKS.y, metres)
		scale = Vector2.ONE * lerpf(1.0, SMALL, far)
		modulate.a = lerpf(0.4, 1.0, smoothstep(1.0, CLOSE, metres))
		z_index = -mini(ceili(metres), 200)

	## The thing is down.
	func go() -> void:
		var motion := create_tween().set_parallel()
		motion.tween_property(self, "scale", scale * 1.9, 0.3).set_ease(Tween.EASE_OUT)
		motion.tween_property(self, "modulate:a", 0.0, 0.3)
		motion.chain().tween_callback(queue_free)


## Shows the way to what is not in view.
class Arrow:
	extends Control
	## Which way it looks, and where round the middle of the screen it is.
	var way := Vector2.RIGHT:
		set(value):
			if not way.is_equal_approx(value):
				way = value
				queue_redraw()
	var _color: Color
	var _share: float

	func _init(bonus: bool) -> void:
		_color = Look.BONE if bonus else Look.ORANGE
		_share = 0.72 if bonus else 1.0
		mouse_filter = MOUSE_FILTER_IGNORE
		modulate.a = 0.0

	func _draw() -> void:
		var tip := way * TALL * 0.75 * _share
		var side := way.orthogonal() * SIZE * 0.85 * _share
		Markers.shape(self, [tip, side - tip, tip * -0.45, -side - tip], _color)

	## Metres go to its inner side.
	func label() -> Vector2:
		var free := Vector2(LABEL.x * 0.5 + 22.0, LABEL.y * 0.5 + 22.0)
		return way * -minf(free.x / maxf(absf(way.x), 0.01), free.y / maxf(absf(way.y), 0.01))


class Metres:
	extends Control
	var count := -1:
		set(value):
			if count != value:
				count = value
				queue_redraw()

	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
		visible = false

	func box() -> Rect2:
		return Rect2(position - LABEL * 0.5, LABEL)

	func _draw() -> void:
		draw_rect(Rect2(-LABEL * 0.5, LABEL), Color(Look.INK, 0.74))
		var at := Vector2(-LABEL.x * 0.5, LETTERS * 0.36)
		var words := "%d м" % count
		draw_string(Look.NOTE, at, words, HORIZONTAL_ALIGNMENT_CENTER, LABEL.x, LETTERS, Look.BONE)


## The signs of the goal, or those of the bonuses.
class Kind:
	extends RefCounted
	var bonus: bool
	var signs: Array[Sign] = []
	var arrow: Arrow
	var metres: Metres
	## The one that tells its metres.
	var told: Sign
	var blind := 0.0

	func _init(is_bonus: bool) -> void:
		bonus = is_bonus
		arrow = Arrow.new(bonus)
		metres = Metres.new()


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	for kind in _kinds:
		add_child(kind.arrow)
		add_child(kind.metres)


static func shape(on: Control, points: PackedVector2Array, color: Color) -> void:
	on.draw_colored_polygon(points, color)
	points.append(points[0])
	on.draw_polyline(points, Color(Look.INK, 0.8), 2.5, true)


func clear() -> void:
	for kind in _kinds:
		for one in kind.signs:
			one.queue_free()
		kind.signs.clear()
		kind.told = null
		kind.blind = 0.0
		kind.arrow.modulate.a = 0.0
		kind.metres.visible = false


## A few times a second: where there is still something to do.
func tell(goals: PackedVector3Array, bonuses: PackedVector3Array) -> void:
	_sort_out(_kinds[0], goals)
	_sort_out(_kinds[1], bonuses)


## What was there keeps its sign, also if it has moved a little.
func _sort_out(kind: Kind, points: PackedVector3Array) -> void:
	var left := kind.signs.duplicate()
	var fresh := PackedVector3Array()
	for point in points:
		var same := left.find_custom(func(one: Sign) -> bool: return one.at == point)
		if same < 0:
			fresh.append(point)
		else:
			left.remove_at(same)
	for point in fresh:
		var moved := left.find_custom(
			func(one: Sign) -> bool: return one.at.distance_to(point) < SAME
		)
		if moved >= 0:
			(left[moved] as Sign).at = point
			left.remove_at(moved)
			continue
		var made := Sign.new(kind.bonus, point)
		made.visible = false
		kind.signs.append(made)
		add_child(made)
	for one: Sign in left:
		kind.signs.erase(one)
		if kind.told == one:
			kind.told = null
		one.go()


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or not is_visible_in_tree():
		return
	var back := get_global_transform().affine_inverse()
	for kind in _kinds:
		_place(kind, camera, back, delta / Engine.time_scale)
	var goal := _kinds[0].metres
	var extra := _kinds[1].metres
	extra.modulate.a = 0.0 if goal.visible and goal.box().intersects(extra.box()) else 1.0


func _place(kind: Kind, camera: Camera3D, back: Transform2D, delta: float) -> void:
	var nearest: Sign
	var in_view: Sign
	for one in kind.signs:
		one.follow(camera, back, size)
		if nearest == null or one.metres < nearest.metres:
			nearest = one
		if one.seen and (in_view == null or one.metres < in_view.metres):
			in_view = one
	if kind.told and kind.told.seen and in_view.metres > kind.told.metres - RATHER:
		in_view = kind.told
	kind.told = in_view
	kind.blind = 0.0 if in_view or nearest == null else kind.blind + delta
	var lost := kind.blind > WAITS and nearest.metres > NEAR
	var arrow := kind.arrow
	arrow.modulate.a = move_toward(arrow.modulate.a, 1.0 if lost else 0.0, delta * FADES)
	if nearest and in_view == null:
		_point(arrow, camera, nearest.at)
	var metres := kind.metres
	metres.visible = in_view != null and in_view.metres > CLOSE or arrow.modulate.a > 0.5
	if in_view:
		metres.position = in_view.position
		metres.position.y -= in_view.height() + GAP + LABEL.y * 0.5
		metres.count = roundi(in_view.metres)
	elif nearest:
		metres.position = arrow.position + arrow.label()
		metres.count = roundi(nearest.metres)


## Round the middle like on a compass, straight behind is below: so it never jumps.
func _point(arrow: Arrow, camera: Camera3D, at: Vector3) -> void:
	var view := camera.get_global_transform_interpolated()
	var ahead := Vector2(-view.basis.z.x, -view.basis.z.z)
	var there := Vector2(at.x - view.origin.x, at.z - view.origin.z)
	var way := Vector2.UP.rotated(ahead.angle_to(there))
	var free := Rect2(SIDES, TOP, size.x - 2.0 * SIDES, size.y - TOP - BOTTOM)
	var half := free.size * 0.5
	var out := minf(half.x / maxf(absf(way.x), 0.001), half.y / maxf(absf(way.y), 0.001))
	arrow.position = free.get_center() + way * out
	arrow.way = way.snappedf(0.02)
