class_name DesertScatter
extends Node3D
## Grass, bushes and stones around the eye, one batch per kind and 64 m cell. The same cell always
## grows the same plants.

const CELL := 64.0
## Half width and height of a kind at scale 1: what its shadow looks like.
const BODIES: Dictionary[StringName, Vector2] = {
	&"grass_a": Vector2(0.16, 0.20),
	&"grass_b": Vector2(0.16, 0.17),
	&"bush_a": Vector2(0.42, 0.42),
	&"bush_b": Vector2(0.30, 0.28),
	&"boulder_a": Vector2(0.80, 0.80),
	&"boulder_b": Vector2(0.85, 0.95),
	&"boulder_c": Vector2(0.90, 0.60),
}

## Farther than this many metres small things are not drawn.
const SEEN: Dictionary[StringName, float] = {
	&"pebble": 75.0,
	&"boulder_a": 130.0,
	&"boulder_c": 130.0,
}

@export var radius := 2

var biomes: Array[Biome] = []
var ground: GroundMap
var solid: DesertSolid
var meshes: Dictionary[StringName, Mesh] = {}
## Towards the sun.
var sun := Vector3.UP

var _cells: Dictionary[Vector2i, Node3D] = {}
var _wanted: Array[Vector2i] = []
var _center := Vector2i.MAX
var _blot := PlaneMesh.new()
var _blots: Array[Transform3D] = []
var _feet: Array[Transform2D] = []


func setup(shade_map: Texture2D, noise: Texture2D) -> void:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/ground_blot.gdshader")
	m.set_shader_parameter("shade_map", shade_map)
	m.set_shader_parameter("noise_map", noise)
	_blot.size = Vector2.ONE
	_blot.material = m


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
	_plant(root, rng, &"boulder_a", 2.0 + stones * 2.0, Vector2(0.08, 0.4), 0.2)
	_plant(root, rng, &"boulder_c", 2.0 + stones * 2.0, Vector2(0.08, 0.4), 0.2)
	_plant(root, rng, &"boulder_b", 26.0, Vector2(0.3, 2.4), 0.3, true)
	_plant(root, rng, &"boulder_a", 60.0, Vector2(0.1, 0.44), 0.25, true)
	_plant(root, rng, &"pebble", 14.0 + stones * 12.0, Vector2(0.03, 0.14), 0.2)
	_lay_blots(root)
	add_child(root)
	return root


func _plant(
	root: Node3D,
	rng: RandomNumberGenerator,
	kind: StringName,
	count: float,
	size: Vector2,
	sink: float,
	is_scree := false
) -> void:
	var spots: Array[Transform3D] = []
	var feet: Array[Transform2D] = []
	if is_scree:
		feet = _feet_near(Vector2(root.position.x, root.position.z) + Vector2.ONE * CELL * 0.5)
		if feet.is_empty():
			return
	for i in roundi(count * rng.randf_range(0.6, 1.4)):
		var p := Vector3(rng.randf() * CELL, 0.0, rng.randf() * CELL)
		var scaled := lerpf(size.x, size.y, pow(rng.randf(), 3.0))
		var yaw := rng.randf() * TAU
		var x := root.position.x + p.x
		var z := root.position.z + p.z
		if maxf(absf(x), absf(z)) > GroundMap.HALF or ground.normal(x, z).y < 0.93:
			continue
		if is_scree and not _is_scree(feet, Vector2(x, z), rng.randf()):
			continue
		p.y = ground.height(x, z) - sink * scaled
		spots.append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * scaled), p))
		if BODIES.has(kind):
			_blots.append(_blot_of(BODIES[kind] * scaled, x, z, root.position))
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
	node.visibility_range_end = SEEN.get(kind, 0.0)
	root.add_child(node)


## Remembers where a landmark stands, to strew fallen stones around its foot.
func add_foot(node: MeshInstance3D) -> void:
	var half := node.mesh.get_aabb().size * node.scale * 0.5
	var middle := node.transform * node.mesh.get_aabb().get_center()
	var x := Vector2(node.basis.x.x, node.basis.x.z).normalized() * half.x
	var y := Vector2(node.basis.z.x, node.basis.z.z).normalized() * half.z
	_feet.append(Transform2D(x, y, Vector2(middle.x, middle.z)))


func _feet_near(at: Vector2) -> Array[Transform2D]:
	return _feet.filter(
		func(f: Transform2D) -> bool:
			return at.distance_to(f.origin) < maxf(f.x.length(), f.y.length()) * 1.35 + CELL * 0.71
	)


## Thick right at the foot, thinner away from it.
func _is_scree(feet: Array[Transform2D], at: Vector2, chance: float) -> bool:
	for f in feet:
		var out := (f.affine_inverse() * at).length()
		if out > 0.72 and out < 1.35 and chance < 1.0 - absf(out - 0.92) / 0.43:
			return true
	return false


## A strip from under the body to where the shadow of its top falls, laid along the slope.
func _blot_of(body: Vector2, x: float, z: float, origin: Vector3) -> Transform3D:
	var away := -Vector2(sun.x, sun.z) / sun.y * body.y * 0.8
	var tip := Vector2(x, z) + away
	var from := Vector3(x, ground.height(x, z), z)
	var to := Vector3(tip.x, ground.height(tip.x, tip.y), tip.y)
	from -= (to - from).normalized() * body.x * 0.7
	var along := to - from
	var wide := along.cross(ground.normal((x + tip.x) * 0.5, (z + tip.y) * 0.5)).normalized()
	var up := wide.cross(along).normalized()
	var middle := (from + to) * 0.5 - origin + up * 0.02
	return Transform3D(Basis(wide * body.x * 2.6, up, along), middle)


func _lay_blots(root: Node3D) -> void:
	if _blots.is_empty():
		return
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_custom_data = true
	batch.mesh = _blot
	batch.instance_count = _blots.size()
	for i in _blots.size():
		batch.set_instance_transform(i, _blots[i])
		batch.set_instance_custom_data(i, Color(1.0, 0.0, 0.0))
	_blots.clear()
	var node := MultiMeshInstance3D.new()
	node.multimesh = batch
	root.add_child(node)
