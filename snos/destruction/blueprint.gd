class_name Blueprint
extends RefCounted
## A building as art/fracture.py wrote it: shards, bonds and meshes, in the building's own space.

const MATERIAL_ORDER: Array[StringName] = [
	&"brick", &"wood", &"concrete", &"glass", &"metal", &"slate"
]

static var _cache: Dictionary[String, Blueprint] = {}
static var _materials: Array[DestructMaterial] = []

var shard_count := 0
var element_count := 0
var center: PackedVector3Array
var volume: PackedFloat32Array
var radius: PackedFloat32Array
var material: PackedInt32Array
var element: PackedInt32Array
var element_first: PackedInt32Array
var element_cluster: PackedInt32Array
var anchored: PackedInt32Array
var hull_first: PackedInt32Array
var hull: PackedVector3Array
var bond_a: PackedInt32Array
var bond_b: PackedInt32Array
var bond_area: PackedFloat32Array
var bond_joint: PackedFloat32Array
var bond_middle: PackedVector3Array
var surfaces: Array = []

var _bytes: PackedByteArray
var _layout: Dictionary


static func read(building: String) -> Blueprint:
	if not _cache.has(building):
		var blueprint := Blueprint.new()
		blueprint._load("res://buildings/%s/%s" % [building, building])
		_cache[building] = blueprint
	return _cache[building]


static func materials() -> Array[DestructMaterial]:
	if _materials.is_empty():
		for key in MATERIAL_ORDER:
			_materials.append(load("res://materials/destruct/%s.tres" % key))
	return _materials


func surface_arrays(key: String, base_ident: int) -> Array:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vectors(key + "_v")
	arrays[Mesh.ARRAY_NORMAL] = _vectors(key + "_n")
	arrays[Mesh.ARRAY_TANGENT] = _floats(key + "_t")
	arrays[Mesh.ARRAY_TEX_UV] = _part(key + "_u").to_vector2_array()
	arrays[Mesh.ARRAY_COLOR] = _part(key + "_c").to_color_array()
	var drive := _floats(key + "_d")
	for i in range(0, drive.size(), 4):
		drive[i] += base_ident
	arrays[Mesh.ARRAY_CUSTOM0] = drive
	arrays[Mesh.ARRAY_INDEX] = _ints(key + "_i")
	return arrays


func _load(path: String) -> void:
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path + ".json"))
	_bytes = FileAccess.get_file_as_bytes(path + ".bin")
	_layout = info.arrays
	surfaces = info.surfaces
	shard_count = int(info.shards)
	element_count = int(info.elements)
	center = _vectors("center")
	volume = _floats("volume")
	radius = _floats("radius")
	material = _ints("material")
	element = _ints("element")
	element_first = _ints("element_first")
	element_cluster = _ints("element_cluster")
	anchored = _ints("anchored")
	hull_first = _ints("hull_first")
	hull = _vectors("hull")
	bond_a = _ints("bond_a")
	bond_b = _ints("bond_b")
	bond_area = _floats("bond_area")
	bond_joint = _floats("bond_joint")
	bond_middle = _vectors("bond_middle")


func _part(key: String) -> PackedByteArray:
	var at: Array = _layout[key]
	return _bytes.slice(int(at[0]), int(at[0]) + int(at[1]))


func _floats(key: String) -> PackedFloat32Array:
	return _part(key).to_float32_array()


func _ints(key: String) -> PackedInt32Array:
	return _part(key).to_int32_array()


func _vectors(key: String) -> PackedVector3Array:
	return _part(key).to_vector3_array()
