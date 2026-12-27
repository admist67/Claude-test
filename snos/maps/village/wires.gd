class_name Wires
extends MeshInstance3D
## Wires between poles and houses. They hang still until what holds them moves, then swing after it
## and tear when pulled too hard.

const POINTS := 9
## Longer than its own length by this much, a wire tears.
const TEARS := 1.1
const FIRM := 6
const DAMP := 0.985
const RESTS_AFTER := 1.2
const GROUP := &"wires"
## Metres beside a wire that still count as looking at it, for each metre it is away.
const SEEN := 0.045
## Farther than this from the straight line between its ends no wire hangs.
const HANGS := 2.5


class Rope:
	var ends: Array[Dictionary] = [{}, {}]
	var home: PackedVector3Array
	var now: PackedVector3Array
	var before: PackedVector3Array
	var link := 0.0
	var calm := RESTS_AFTER
	## What held it was cleared away, and the wire with it.
	var gone := false


var _ropes: Array[Rope] = []
var _site: Demolition
var _drawn := false


func _init(site: Demolition) -> void:
	_site = site
	top_level = true
	add_to_group(GROUP)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	mesh = ArrayMesh.new()
	var look := ShaderMaterial.new()
	look.shader = preload("res://maps/village/wire.gdshader")
	material_override = look
	if site is Worksite:
		(site as Worksite).cleared.connect(_take_down)


## The nearest wire that a look from a point meets no farther than `reach`: {position, wire, end},
## where `end` is the one it would come down from. Empty if there is none.
func look_at_wire(from: Vector3, way: Vector3, reach: float) -> Dictionary:
	var found := {}
	for rope in _ropes:
		if rope.gone or not (rope.ends[0].held and rope.ends[1].held):
			continue
		for i in POINTS - 1:
			var near := Geometry3D.get_closest_points_between_segments(
				from, from + way * reach, rope.now[i], rope.now[i + 1]
			)
			var far := from.distance_to(near[0])
			if near[0].distance_to(near[1]) < far * SEEN:
				reach = far
				found = {"position": near[1], "wire": rope, "end": int(i >= POINTS / 2)}
	return found


## Cuts what look_at_wire() has found.
func cut(found: Dictionary) -> void:
	(found.wire as Rope).ends[found.end].held = false
	(found.wire as Rope).calm = 0.0


## Both ends are riders, see Demolition.ride(), or only a point of what never moves.
## Without a site they are only a view: nothing pulls at them.
func _ready() -> void:
	set_physics_process(_site != null)


func hang(from: Dictionary, to: Dictionary, sag: float) -> void:
	var rope := Rope.new()
	rope.ends = [from, to]
	for i in POINTS:
		var t := i / float(POINTS - 1)
		var at := (from.point as Vector3).lerp(to.point, t)
		rope.home.append(at + Vector3.DOWN * sag * 4.0 * t * (1.0 - t))
	var length := 0.0
	for i in POINTS - 1:
		length += rope.home[i].distance_to(rope.home[i + 1])
	rope.link = length / (POINTS - 1)
	_ropes.append(rope)
	_drawn = false
	_reset(rope)
	if _site == null:
		_draw()


## Something so wide flies from here to there and takes the wires in its way off their nearer end.
func mow(from: Vector3, to: Vector3, wide: float) -> void:
	for rope in _ropes:
		if rope.gone or not (rope.ends[0].held and rope.ends[1].held):
			continue
		if _apart(from, to, rope.now[0], rope.now[POINTS - 1]) > wide + HANGS:
			continue
		for i in POINTS - 1:
			if _apart(from, to, rope.now[i], rope.now[i + 1]) < wide:
				_tear(rope, int(i * 2 >= POINTS - 1))
				rope.calm = 0.0
				break


func _apart(from: Vector3, to: Vector3, a: Vector3, b: Vector3) -> float:
	var near := Geometry3D.get_closest_points_between_segments(from, to, a, b)
	return near[0].distance_to(near[1])


func restore() -> void:
	for rope in _ropes:
		_reset(rope)
	_drawn = false


func _reset(rope: Rope) -> void:
	rope.now = rope.home.duplicate()
	rope.before = rope.home.duplicate()
	rope.calm = RESTS_AFTER
	rope.gone = false
	for rider in rope.ends:
		rider.held = true
		rider.at = rider.point


## A building is not there any more, and no wire leads to it.
func _take_down() -> void:
	for rope in _ropes:
		for rider in rope.ends:
			if rider.held and _way_of(rider) == null:
				rope.gone = true
				_drawn = false


func _way_of(rider: Dictionary) -> Variant:
	return _site.ride_transform(rider) if rider.has("structure") else Transform3D.IDENTITY


func _physics_process(delta: float) -> void:
	for rope in _ropes:
		if rope.gone:
			continue
		var pulled := false
		for rider in rope.ends:
			if not rider.held:
				continue
			var way: Variant = _way_of(rider)
			if way == null:
				rider.held = false
				pulled = true
				continue
			var at := (way as Transform3D) * (rider.point as Vector3)
			if at.distance_squared_to(rider.at) > 1e-5:
				rider.at = at
				pulled = true
		if pulled:
			rope.calm = 0.0
		if rope.calm < RESTS_AFTER:
			_swing(rope, delta)
			_drawn = false
	if not _drawn:
		_draw()


func _swing(rope: Rope, delta: float) -> void:
	var fall := Vector3.DOWN * 9.8 * delta * delta
	var most := 0.0
	for i in POINTS:
		var at := rope.now[i]
		var next := at + (at - rope.before[i]) * DAMP + fall
		if next.y < 0.03:  # drags on the ground
			next = Vector3(lerpf(at.x, next.x, 0.3), 0.03, lerpf(at.z, next.z, 0.3))
		rope.before[i] = at
		rope.now[i] = next
	for turn in FIRM:
		_pin(rope)
		for i in POINTS - 1:
			var apart := rope.now[i + 1] - rope.now[i]
			var length := apart.length()
			if length > rope.link:
				var fix := apart * (0.5 * (length - rope.link) / length)
				rope.now[i] += fix
				rope.now[i + 1] -= fix
	_pin(rope)
	for i in POINTS:
		most = maxf(most, rope.now[i].distance_squared_to(rope.before[i]))
	rope.calm = rope.calm + delta if most < 2e-5 else 0.0
	if rope.ends[0].held and rope.ends[1].held:
		var reach := (rope.ends[0].at as Vector3).distance_to(rope.ends[1].at)
		if reach > rope.link * (POINTS - 1) * TEARS:
			_tear(rope, randi() % 2)


func _pin(rope: Rope) -> void:
	if rope.ends[0].held:
		rope.now[0] = rope.ends[0].at
	if rope.ends[1].held:
		rope.now[POINTS - 1] = rope.ends[1].at


func _tear(rope: Rope, torn: int) -> void:
	rope.ends[torn].held = false
	var at: Vector3 = rope.ends[torn].at
	_site.fx.sounds.play("metal_hit", at, 0.7, 1.7)
	_site.fx.ricochet(at, Vector3.DOWN * 0.5)


func _draw() -> void:
	_drawn = true
	var points := PackedVector3Array()
	var along := PackedVector3Array()
	var sides := PackedVector2Array()
	var order := PackedInt32Array()
	for rope in _ropes:
		if rope.gone:
			continue
		for i in POINTS:
			var way := rope.now[mini(i + 1, POINTS - 1)] - rope.now[maxi(i - 1, 0)]
			for side: float in [-1.0, 1.0]:
				points.append(rope.now[i])
				along.append(way)
				sides.append(Vector2(side, 0))
			if i > 0:
				var n := points.size() - 4
				order.append_array([n, n + 1, n + 2, n + 1, n + 3, n + 2])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_NORMAL] = along
	arrays[Mesh.ARRAY_TEX_UV] = sides
	arrays[Mesh.ARRAY_INDEX] = order
	var ribbon: ArrayMesh = mesh
	ribbon.clear_surfaces()
	if not points.is_empty():
		ribbon.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
