class_name Greenery
extends Node3D
## Grass, garden plants and the woods around: many copies of few meshes, drawn by squares of the
## map so that what is far or behind is not drawn at all. A blast mows it down.

const SQUARE := 24.0

var _wanted: Dictionary[String, Dictionary] = {}
var _fields: Array[Dictionary] = []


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
		_fields.append({"field": field, "spots": spots, "box": field.get_aabb(), "mown": false})
	_wanted.erase(kind)


func mow(point: Vector3, radius: float) -> void:
	for entry in _fields:
		if not (entry.box as AABB).grow(radius).has_point(point):
			continue
		var field: MultiMesh = entry.field
		for i in (entry.spots as Array).size():
			var at: Transform3D = entry.spots[i]
			var away := at.origin.distance_to(point) / radius
			if away < 1.0:  # near ones are gone, the rest is pressed down
				entry.mown = true
				var left := smoothstep(0.55, 1.0, away)
				field.set_instance_transform(i, at.scaled_local(Vector3(left, left * left, left)))


func restore() -> void:
	for entry in _fields:
		if entry.mown:
			entry.mown = false
			for i in (entry.spots as Array).size():
				(entry.field as MultiMesh).set_instance_transform(i, entry.spots[i])
