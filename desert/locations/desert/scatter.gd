class_name DesertScatter
extends Node3D
## Grass, bushes and stones around the eye, one batch per kind and 64 m cell. The same cell always
## grows the same plants.

const CELL := 64.0
const KINDS: Array[StringName] = [&"grass_a", &"grass_b", &"bush_a", &"bush_b", &"boulder_b"]

@export var radius := 2

var biomes: Array[Biome] = []
var ground: GroundMap
var solid: DesertSolid
var meshes: Dictionary[StringName, Mesh] = {}

var _cells: Dictionary[Vector2i, Node3D] = {}
var _wanted: Array[Vector2i] = []
var _center := Vector2i.MAX


## Grows at most one cell per call to keep the frame even; `all` fills everything at once.
func focus(at: Vector3, all := false) -> void:
	var center := Vector2i((Vector2(at.x, at.z) / CELL).floor())
	if center != _center:
		_center = center
		_refresh()
	while not _wanted.is_empty():
		var cell: Vector2i = _wanted.pop_front()
		_cells[cell] = _grow(cell)
		if not all:
			return


func reset() -> void:
	_center = Vector2i.MAX


func _refresh() -> void:
	_wanted.clear()
	for cell: Vector2i in _cells.keys():
		if maxi(absi(cell.x - _center.x), absi(cell.y - _center.y)) > radius:
			_cells[cell].queue_free()
			_cells.erase(cell)
	for i in range(-radius, radius + 1):
		for j in range(-radius, radius + 1):
			var cell := _center + Vector2i(i, j)
			if not _cells.has(cell):
				_wanted.append(cell)
	_wanted.sort_custom(
		func(a: Vector2i, b: Vector2i) -> bool:
			return (a - _center).length_squared() < (b - _center).length_squared()
	)


func _grow(cell: Vector2i) -> Node3D:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(cell)
	var root := Node3D.new()
	root.position = Vector3(cell.x, 0.0, cell.y) * CELL
	var middle := (Vector2(cell) + Vector2.ONE * 0.5) * CELL
	var weights := ground.weights(middle.x, middle.y)
	var grass := float(Biome.mix(biomes, weights, &"grass"))
	var bushes := float(Biome.mix(biomes, weights, &"bushes"))
	var stones := float(Biome.mix(biomes, weights, &"stones"))
	_plant(root, rng, &"grass_a", grass * 0.6, Vector2(0.7, 1.7), 0.02)
	_plant(root, rng, &"grass_b", grass * 0.4, Vector2(0.7, 1.7), 0.02)
	_plant(root, rng, &"bush_a", bushes * 0.5, Vector2(0.7, 2.0), 0.03)
	_plant(root, rng, &"bush_b", bushes * 0.5, Vector2(0.7, 2.0), 0.03)
	_plant(root, rng, &"boulder_b", stones, Vector2(0.2, 1.5), 0.25)
	add_child(root)
	return root


func _plant(
	root: Node3D,
	rng: RandomNumberGenerator,
	kind: StringName,
	count: float,
	size: Vector2,
	sink: float
) -> void:
	var spots: Array[Transform3D] = []
	for i in roundi(count * rng.randf_range(0.6, 1.4)):
		var p := Vector3(rng.randf() * CELL, 0.0, rng.randf() * CELL)
		var scaled := lerpf(size.x, size.y, pow(rng.randf(), 3.0))
		var yaw := rng.randf() * TAU
		var x := root.position.x + p.x
		var z := root.position.z + p.z
		if maxf(absf(x), absf(z)) > GroundMap.HALF or ground.normal(x, z).y < 0.93:
			continue
		p.y = ground.height(x, z) - sink * scaled
		spots.append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scaled), p))
	if spots.is_empty():
		return
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.mesh = meshes[kind]
	batch.instance_count = spots.size()
	for i in spots.size():
		batch.set_instance_transform(i, spots[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = batch
	if kind == &"boulder_b":
		solid.add_stones(root, spots)
	if kind.begins_with("grass"):
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(node)
