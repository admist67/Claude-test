class_name Scars
extends MultiMeshInstance3D
## Marks that a tool leaves on what stands: the cut of a chain, the notch of an axe. Each belongs to
## the shard it was made on and goes when that does.

## Seen to once in so many ticks.
const TICKS := 6

## Building and shard under each mark, empty where there is none.
var _on: Array[Dictionary] = []
var _next := 0


func _init(shape: Mesh, look: Material, count: int) -> void:
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	top_level = true
	material_override = look
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = shape
	multimesh.instance_count = count
	custom_aabb = AABB(Vector3.ONE * -500.0, Vector3.ONE * 1000.0)
	_on.resize(count)
	clear()


func clear() -> void:
	for i in _on.size():
		_take_off(i)


## Puts a mark on what the ray met, if it stands. Returns its number, or -1.
func put(spot: Dictionary, at: Transform3D) -> int:
	if spot.is_empty() or spot.structure.group[spot.shard] != 0:
		return -1
	var number := _next
	_next = (_next + 1) % _on.size()
	change(number, spot, at)
	return number


func change(number: int, spot: Dictionary, at: Transform3D) -> void:
	_on[number] = spot
	multimesh.set_instance_transform(number, at)


## The mark on this building that lies no farther than this from a point, or -1.
func near(spot: Dictionary, reach: float) -> int:
	for i in _on.size():
		if (
			not _on[i].is_empty()
			and _on[i].structure == spot.structure
			and (_on[i].point as Vector3).distance_to(spot.point) < reach
		):
			return i
	return -1


func spot_of(number: int) -> Dictionary:
	return _on[number]


func _physics_process(_delta: float) -> void:
	if Engine.get_physics_frames() % TICKS != 0:
		return
	for i in _on.size():
		if not _on[i].is_empty() and (_on[i].structure as Structure).group[_on[i].shard] != 0:
			_take_off(i)


func _take_off(number: int) -> void:
	_on[number] = {}
	multimesh.set_instance_transform(
		number, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO)
	)
