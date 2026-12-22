class_name DesertTerrain
extends Node3D
## Terrain as a quadtree of flat patches the shader lifts: 2 m cells near the eye, doubling with
## distance. Each level melts into the next one before the switch, so there are no cracks or pops.

const CELLS := 32
const LEVELS := 7
const FINEST := 2.0
const ROOT := 4096.0
const HEIGHTS := Vector2(-25.0, 75.0)

## Patch sizes a level reaches out to. Higher is finer and heavier; below 2 cracks appear.
@export_range(2.0, 5.0) var detail := 3.0

var material: ShaderMaterial

var _full: Mesh
var _quarter: Mesh
var _patches: Array[MeshInstance3D] = []
var _used := 0
var _eye := Vector3.INF


func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	_full = _build_patch(CELLS)
	@warning_ignore("integer_division")
	_quarter = _build_patch(CELLS / 2)


## Rebuilds the patches around the eye; `above` is its height over the ground.
func focus(at: Vector3, above: float) -> void:
	var eye := Vector3(snappedf(at.x, 1.0), snappedf(maxf(above, 0.0), 1.0), snappedf(at.z, 1.0))
	if eye == _eye:
		return
	_eye = eye
	material.set_shader_parameter("lod_eye", eye)
	material.set_shader_parameter("lod_reach", detail * CELLS)
	_used = 0
	for i in range(-1, 2):
		for j in range(-1, 2):
			_select(Vector2(i - 0.5, j - 0.5) * ROOT, LEVELS - 1)
	for i in range(_used, _patches.size()):
		_patches[i].visible = false


func _select(corner: Vector2, level: int) -> void:
	var size := FINEST * CELLS * (1 << level)
	if level == 0 or not _reaches(corner, size, level - 1):
		_place(_full, corner, level)
		return
	var half := size * 0.5
	for i in 2:
		for j in 2:
			var child := corner + Vector2(i, j) * half
			if _reaches(child, half, level - 1):
				_select(child, level - 1)
			else:
				_place(_quarter, child, level)


func _reaches(corner: Vector2, size: float, level: int) -> bool:
	var eye := Vector2(_eye.x, _eye.z)
	var gap := eye - eye.clamp(corner, corner + Vector2.ONE * size)
	var reach := detail * CELLS * FINEST * (1 << level)
	return gap.length_squared() + _eye.y * _eye.y < reach * reach


func _place(mesh: Mesh, corner: Vector2, level: int) -> void:
	if _used == _patches.size():
		var fresh := MeshInstance3D.new()
		fresh.material_override = material
		fresh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(fresh)
		_patches.append(fresh)
	var patch := _patches[_used]
	_used += 1
	var step := FINEST * (1 << level)
	patch.mesh = mesh
	patch.transform = Transform3D(
		Basis.from_scale(Vector3(step, 1.0, step)), Vector3(corner.x, 0.0, corner.y)
	)
	patch.visible = true


func _build_patch(cells: int) -> ArrayMesh:
	var points := PackedVector3Array()
	var indices := PackedInt32Array()
	var row := cells + 1
	for j in row:
		for i in row:
			points.append(Vector3(i, 0.0, j))
	for j in cells:
		for i in cells:
			var a := j * row + i
			indices.append_array([a, a + 1, a + row, a + 1, a + row + 1, a + row])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.custom_aabb = AABB(
		Vector3(0.0, HEIGHTS.x, 0.0), Vector3(cells, HEIGHTS.y - HEIGHTS.x, cells)
	)
	return mesh
