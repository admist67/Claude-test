class_name DesertSolid
extends Node3D
## What bodies bump into: ground cut into tiles around the vehicle, landmarks, stones, the map edge.

const GROUND_LAYER := 1
const ROCK_LAYER := 2
const TILE := 32.0
const CELLS := 16
const AROUND := 2
const EDGE := 2020.0
## Smaller stones are only for the eye.
const SMALLEST_STONE := 0.45
## Metres of a landmark's foot that bend down to a falling slope; rock.gdshader does the same.
const FOOT := 10.0

var ground: GroundMap
var stone: Shape3D

var _tiles: Dictionary[Vector2i, StaticBody3D] = {}
var _jobs: Dictionary[Vector2i, int] = {}
var _ready_faces: Dictionary[Vector2i, PackedVector3Array] = {}
var _lock := Mutex.new()
var _shapes: Dictionary[Mesh, Shape3D] = {}


func _ready() -> void:
	for side: Vector3 in [Vector3.LEFT, Vector3.RIGHT, Vector3.FORWARD, Vector3.BACK]:
		var wall := WorldBoundaryShape3D.new()
		wall.plane = Plane(side, -EDGE)
		_add_body(self, wall, GROUND_LAYER, Transform3D.IDENTITY)


func _exit_tree() -> void:
	for cell in _jobs:
		WorkerThreadPool.wait_for_task_completion(_jobs[cell])


## Keeps ground under and around the point. The tile right below is made at once if it is missing;
## the others are cut on a worker thread and put in place one per call.
func focus(at: Vector3) -> void:
	var center := Vector2i((Vector2(at.x, at.z) / TILE).floor())
	if not _tiles.has(center):
		_place_tile(center, _cut(center))
	for i in range(-AROUND, AROUND + 1):
		for j in range(-AROUND, AROUND + 1):
			var cell := center + Vector2i(i, j)
			if not _tiles.has(cell) and not _jobs.has(cell):
				_jobs[cell] = WorkerThreadPool.add_task(_cut_later.bind(cell))
	for cell: Vector2i in _jobs.keys():
		if WorkerThreadPool.is_task_completed(_jobs[cell]):
			WorkerThreadPool.wait_for_task_completion(_jobs[cell])
			_jobs.erase(cell)
			_lock.lock()
			var faces := _ready_faces[cell]
			_ready_faces.erase(cell)
			_lock.unlock()
			if not _tiles.has(cell):
				_place_tile(cell, faces)
			return
	for cell: Vector2i in _tiles.keys():
		if maxi(absi(cell.x - center.x), absi(cell.y - center.y)) > AROUND + 1:
			_tiles[cell].queue_free()
			_tiles.erase(cell)
			return


func add_landmark(node: MeshInstance3D) -> void:
	var shape := _draped(node)
	if shape == null:
		if not _shapes.has(node.mesh):
			_shapes[node.mesh] = node.mesh.create_trimesh_shape()
		shape = _shapes[node.mesh]
	_add_body(self, shape, ROCK_LAYER, node.transform)


## The shape of a landmark whose foot hangs over a slope and has to reach down to it; null if it
## stands well as it is.
func _draped(node: MeshInstance3D) -> Shape3D:
	var arrays := node.mesh.surface_get_arrays(0)
	var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var size := node.scale.y
	var hangs_most := 0.0
	for p in points:
		if p.y < 0.01:
			var at := node.transform * p
			hangs_most = maxf(hangs_most, at.y - ground.height(at.x, at.z))
	if hangs_most < 0.1:
		return null
	for i in points.size():
		var p := points[i]
		if p.y >= FOOT:
			continue
		var at := node.transform * p
		var hangs := at.y - ground.height(at.x, at.z)
		p.y -= maxf(hangs + 1.0, 0.0) * (1.0 - smoothstep(0.0, FOOT, p.y)) / size
		points[i] = p
	var faces := PackedVector3Array()
	for index: int in arrays[Mesh.ARRAY_INDEX]:
		faces.append(points[index])
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	return shape


func add_stones(root: Node3D, spots: Array[Transform3D]) -> void:
	var body: StaticBody3D = null
	for spot in spots:
		if spot.basis.x.length() < SMALLEST_STONE:
			continue
		if body == null:
			body = StaticBody3D.new()
			body.collision_layer = ROCK_LAYER
			body.collision_mask = 0
			root.add_child(body)
		var part := CollisionShape3D.new()
		part.shape = stone
		part.transform = spot
		body.add_child(part)


func _add_body(parent: Node3D, shape: Shape3D, layer: int, at: Transform3D) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.collision_layer = layer
	body.collision_mask = 0
	body.position = at.origin
	var part := CollisionShape3D.new()
	part.shape = shape
	part.basis = at.basis
	body.add_child(part)
	parent.add_child(body)
	return body


func _cut_later(cell: Vector2i) -> void:
	var faces := _cut(cell)
	_lock.lock()
	_ready_faces[cell] = faces
	_lock.unlock()


func _cut(cell: Vector2i) -> PackedVector3Array:
	var row := CELLS + 1
	var first := cell * CELLS + Vector2i.ONE * int(GroundMap.HALF / GroundMap.STEP)
	var points := PackedVector3Array()
	for j in row:
		for i in row:
			var high := ground.vertex(first.x + i, first.y + j)
			points.append(Vector3(i * GroundMap.STEP, high, j * GroundMap.STEP))
	var faces := PackedVector3Array()
	for j in CELLS:
		for i in CELLS:
			var a := j * row + i
			for index: int in [a, a + 1, a + row, a + 1, a + row + 1, a + row]:
				faces.append(points[index])
	return faces


func _place_tile(cell: Vector2i, faces: PackedVector3Array) -> void:
	var shape := ConcavePolygonShape3D.new()
	shape.set_faces(faces)
	var corner := Vector2(cell) * TILE
	var place := Transform3D(Basis.IDENTITY, Vector3(corner.x, 0.0, corner.y))
	_tiles[cell] = _add_body(self, shape, GROUND_LAYER, place)
