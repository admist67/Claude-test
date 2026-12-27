class_name Blueprint
extends RefCounted
## A building as art/fracture.py wrote it: shards, bonds and meshes, in the building's own space.
## Every copy of the building on the map shares its meshes, colliders and calculated strength.

const MATERIAL_ORDER: Array[StringName] = [
	&"brick", &"wood", &"concrete", &"glass", &"metal", &"slate"
]

## A building this many times higher than wide is a tower.
const SLENDER := 2.6

static var _cache: Dictionary[String, Blueprint] = {}
static var _materials: Array[DestructMaterial] = []

var shard_count := 0
var element_count := 0
var center: PackedVector3Array
var volume: PackedFloat32Array
## Share of the volume that is really material: a barrel is mostly air.
var fill: PackedFloat32Array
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
var name := ""
## Only stands there by its own weight: a good knock takes the whole thing off its place.
var loose := false
## Joules it goes off with once it is broken; 0 for what does not burn.
var fuel := 0.0
## Floors on columns: what stands over a hole goes down with it, however high the house is.
var frame := false
## Goes over whole like a chimney, however far its arms reach: a crane.
var mast := false
## A bridge on legs: it comes down as soon as one end has none any more, however strong its beams.
var legs := false
## One convex shape per shard, points relative to the shard's centre.
var shapes: Array[RID] = []
## Big shards were cut once more: their pieces, a plan of its own without joints. Shard n breaks into
## the pieces from parts_first[n] up to parts_first[n + 1], and those may break again.
var bits: Blueprint
var parts_first: PackedInt32Array
## What the canvas made of the surfaces, see ShardCanvas.
var meshes: Dictionary[Vector2i, ArrayMesh] = {}
var mesh_surfaces: Dictionary[Vector2i, Array] = {}
## Support graph of the first copy; the others take their strength from it.
var pattern: SupportGraph
var box := AABB()
## Many times higher than wide, so it can fall over. Legs and railings count like walls.
var slender := false

## Slender and not of wood, but no crane: it goes over to where it was struck from.
var tower := false
## For a tower: the joints that a level cut through it would meet, metre by metre.
var cuts: Array[PackedInt32Array] = []

var _masses: PackedFloat32Array
var _bytes: PackedByteArray
var _layout: Dictionary


static func read(building: String) -> Blueprint:
	if not _cache.has(building):
		var blueprint := Blueprint.new()
		blueprint._load(building)
		_cache[building] = blueprint
	return _cache[building]


## Only its outline and what one sees of it, for things that never break. Nobody else gets this
## copy, and it is gone with the last one who holds it.
static func skin(building: String) -> Blueprint:
	var blueprint := Blueprint.new()
	blueprint._open(building)
	return blueprint


## Frees what the copies shared, once the map is gone.
static func forget_all() -> void:
	for building in _cache:
		var plan := _cache[building]
		for shape in plan.shapes + (plan.bits.shapes if plan.bits else [] as Array[RID]):
			if shape.is_valid():
				PhysicsServer3D.free_rid(shape)
	_cache.clear()


static func materials() -> Array[DestructMaterial]:
	if _materials.is_empty():
		for key in MATERIAL_ORDER:
			_materials.append(load("res://materials/destruct/%s.tres" % key))
	return _materials


## Kilograms of every shard.
func masses() -> PackedFloat32Array:
	if _masses.is_empty():
		_masses.resize(shard_count)
		for shard in shard_count:
			_masses[shard] = materials()[material[shard]].density * volume[shard] * fill[shard]
	return _masses


func surface_arrays(key: String) -> Array:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = _vectors(key + "_v")
	arrays[Mesh.ARRAY_NORMAL] = _vectors(key + "_n")
	arrays[Mesh.ARRAY_TANGENT] = _floats(key + "_t")
	arrays[Mesh.ARRAY_TEX_UV] = _part(key + "_u").to_vector2_array()
	arrays[Mesh.ARRAY_COLOR] = _part(key + "_c").to_color_array()
	arrays[Mesh.ARRAY_CUSTOM0] = _floats(key + "_d")
	arrays[Mesh.ARRAY_INDEX] = _ints(key + "_i")
	return arrays


## What tells how it looks. The rest is needed to break it.
func _open(building: String) -> Dictionary:
	name = building
	var path := "res://buildings/%s/%s" % [building, building]
	var info: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path + ".json"))
	_bytes = FileAccess.get_file_as_bytes(path + ".bin").decompress(
		int(info.bytes), FileAccess.COMPRESSION_DEFLATE
	)
	_layout = info.arrays
	surfaces = info.surfaces
	shard_count = int(info.shards)
	element_count = int(info.elements)
	center = _vectors("center")
	hull_first = _ints("hull_first")
	hull = _vectors("hull")
	return info


func _load(building: String) -> void:
	var info := _open(building)
	loose = info.loose
	fuel = info.get("fuel", 0.0)
	frame = info.get("frame", false)
	mast = info.get("mast", false)
	legs = info.get("legs", false)
	volume = _floats("volume")
	fill = _floats("fill")
	radius = _floats("radius")
	material = _ints("material")
	element = _ints("element")
	element_first = _ints("element_first")
	element_cluster = _ints("element_cluster")
	anchored = _ints("anchored")
	bond_a = _ints("bond_a")
	bond_b = _ints("bond_b")
	bond_area = _floats("bond_area")
	bond_joint = _floats("bond_joint")
	bond_middle = _vectors("bond_middle")
	_make_shapes()
	if info.has("bits"):
		parts_first = _ints("bits_of_shard")
		bits = _load_bits(int(info.bits.count))


func _load_bits(count: int) -> Blueprint:
	var plan := Blueprint.new()
	plan.name = name
	plan.loose = true
	plan.shard_count = count
	plan.center = _vectors("bits_center")
	plan.volume = _floats("bits_volume")
	plan.fill = _floats("bits_fill")
	plan.radius = _floats("bits_radius")
	plan.material = _ints("bits_material")
	plan.element = _ints("bits_element")
	plan.element_cluster = element_cluster
	plan.element_count = element_count
	plan.hull_first = _ints("bits_hull_first")
	plan.hull = _vectors("bits_hull")
	plan.parts_first = _ints("bits_of_bit")
	plan.shapes.resize(count)
	plan.masses()
	return plan


## Most pieces are never needed, so theirs are made when they break off.
func need_shape(shard: int) -> void:
	if not shapes[shard].is_valid():
		shapes[shard] = _make_shape(shard)


func _make_shape(shard: int) -> RID:
	var shape := PhysicsServer3D.convex_polygon_shape_create()
	PhysicsServer3D.shape_set_data(shape, hull.slice(hull_first[shard], hull_first[shard + 1]))
	return shape


func _make_shapes() -> void:
	box = AABB(center[0], Vector3.ZERO)
	var spread := box
	for shard in shard_count:
		shapes.append(_make_shape(shard))
		box = box.merge(AABB(center[shard], Vector3.ZERO).grow(radius[shard]))
		spread = spread.expand(center[shard])
	slender = mast or legs or spread.size.y > SLENDER * maxf(spread.size.x, spread.size.z)
	if slender:
		_make_cuts()


## Wood bends instead of breaking level by level, so it is left out.
func _make_cuts() -> void:
	for level in ceili(box.size.y) + 1:
		cuts.append(PackedInt32Array())
	for bond in bond_a.size():
		if materials()[material[bond_a[bond]]].chip == &"splinter":
			continue
		var y1 := center[bond_a[bond]].y - box.position.y
		var y2 := center[bond_b[bond]].y - box.position.y
		for level in range(ceili(maxf(minf(y1, y2), 1.0)), floori(maxf(y1, y2)) + 1):
			cuts[level].append(bond)
			tower = not mast and not legs


## The raw arrays are not needed once the canvas has made its meshes.
func drop_source() -> void:
	_bytes = PackedByteArray()


func _part(key: String) -> PackedByteArray:
	var at: Array = _layout[key]
	return _bytes.slice(int(at[0]), int(at[0]) + int(at[1]))


func _floats(key: String) -> PackedFloat32Array:
	return _part(key).to_float32_array()


func _ints(key: String) -> PackedInt32Array:
	return _part(key).to_int32_array()


func _vectors(key: String) -> PackedVector3Array:
	return _part(key).to_vector3_array()
