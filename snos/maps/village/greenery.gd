class_name Greenery
extends Node3D
## Grass, garden plants and the woods around: many copies of few meshes, drawn by squares of the
## map so that what is far or behind is not drawn at all. A blast mows it down.

const SQUARE := 24.0

var _wanted: Dictionary[String, Dictionary] = {}
var _fields: Array[Dictionary] = []


## The only mesh in a model file, dressed.
static func mesh_from(path: String) -> Mesh:
	var source: Node3D = load(path).instantiate()
	var node: MeshInstance3D = source.find_children("*", "MeshInstance3D", true, false)[0]
	var mesh := node.mesh
	source.free()
	SurfaceLibrary.dress_mesh(mesh)
	return mesh


## A tree of the woods around: only a view, it does not break.
static func far_tree(building: String) -> Mesh:
	var plan := Blueprint.read(building)
	ShardCanvas.make_meshes(plan)
	var whole := Vector2i(0, 1)
	var mesh: ArrayMesh = plan.meshes[whole].duplicate()
	for i in mesh.get_surface_count():
		mesh.surface_set_material(i, SurfaceLibrary.solid(plan.mesh_surfaces[whole][i]))
	return mesh


## `far` is how far this kind is drawn; 0 is without limit.
func plant(kind: String, at: Transform3D) -> void:
	if not _wanted.has(kind):
		_wanted[kind] = {}
	var square := Vector2i(floori(at.origin.x / SQUARE), floori(at.origin.z / SQUARE))
	if not _wanted[kind].has(square):
		_wanted[kind][square] = []
	_wanted[kind][square].append(at)


func grow(kind: String, mesh: Mesh, far: float, shadows := false) -> void:
	for square: Vector2i in _wanted.get(kind, {}):
		var spots: Array = _wanted[kind][square]
		var field := MultiMesh.new()
		field.transform_format = MultiMesh.TRANSFORM_3D
		field.mesh = mesh
		field.instance_count = spots.size()
		for i in spots.size():
			field.set_instance_transform(i, spots[i])
		var node := MultiMeshInstance3D.new()
		node.multimesh = field
		if not shadows:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if far > 0.0:
			node.visibility_range_end = far + SQUARE * 0.5
		add_child(node)
		var left := PackedFloat32Array()
		left.resize(spots.size())
		left.fill(1.0)
		_fields.append(
			{"field": field, "spots": spots, "box": field.get_aabb(), "mown": false, "left": left}
		)
	_wanted.erase(kind)


func mow(point: Vector3, radius: float) -> void:
	for entry in _fields:
		if not (entry.box as AABB).grow(radius).has_point(point):
			continue
		var field: MultiMesh = entry.field
		var all_left: PackedFloat32Array = entry.left
		for i in all_left.size():
			var at: Transform3D = entry.spots[i]
			var left := smoothstep(0.55, 1.0, at.origin.distance_to(point) / radius)
			if left < all_left[i]:  # near ones are gone, the rest is pressed down
				all_left[i] = left
				entry.mown = true
				field.set_instance_transform(i, at.scaled_local(Vector3(left, left * left, left)))
		entry.left = all_left


func restore() -> void:
	for entry in _fields:
		if entry.mown:
			entry.mown = false
			(entry.left as PackedFloat32Array).fill(1.0)
			for i in (entry.spots as Array).size():
				(entry.field as MultiMesh).set_instance_transform(i, entry.spots[i])
