extends SceneTree
## Bakes how much sun every vertex of every landmark sees: dunes and other rocks included.
## The sun never moves, so the phone reads one byte instead of drawing shadow maps.
## Run: godot --headless --path . --script res://tools/bake_landmark_sun.gd

const DATA := "res://locations/desert/data/"
const OUT := DATA + "landmark_sun.png"
const WIDTH := 4096
const FAR := 900.0
## The sun is taken a little wider than the real one: edges get soft.
const SPREAD := 0.03
const RAYS := 15


func _initialize() -> void:
	_run()


func _run() -> void:
	var places: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA + "places.json"))
	var s: Array = places["sun"]
	var sun := Vector3(s[0], s[1], s[2]).normalized()
	var side := sun.cross(Vector3.UP).normalized()
	var over := side.cross(sun)
	var rays: Array[Vector3] = []
	for i in RAYS:
		var r := Vector2.from_angle(i * 2.399963) * sqrt((i + 0.5) / RAYS)
		rays.append((sun + (side * r.x + over * r.y) * SPREAD).normalized() * FAR)

	var world := Node3D.new()
	root.add_child(world)
	_add_dunes(world)
	var source: Node = load("res://locations/desert/models/nature.glb").instantiate()
	var shapes: Dictionary[String, Shape3D] = {}
	var spots: Array[Transform3D] = []
	for rock: Dictionary in places["rocks"]:
		var mesh := (source.get_node(NodePath(rock["name"])) as MeshInstance3D).mesh
		if not shapes.has(rock["name"]):
			var shape := mesh.create_trimesh_shape()
			shape.backface_collision = true
			shapes[rock["name"]] = shape
		var at := Transform3D(
			Basis(Vector3.UP, deg_to_rad(rock["yaw"])),
			Vector3(rock["at"][0], rock["at"][1], rock["at"][2])
		)
		at.basis = at.basis.scaled(Vector3.ONE * float(rock["scale"]))
		spots.append(at)
		_add(world, shapes[rock["name"]], at)
	await physics_frame
	await physics_frame

	var space := world.get_world_3d().direct_space_state
	var query := PhysicsRayQueryParameters3D.new()
	var bytes := PackedByteArray()
	for i in spots.size():
		var mesh := (source.get_node(NodePath(places["rocks"][i]["name"])) as MeshInstance3D).mesh
		var arrays := mesh.surface_get_arrays(0)
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		var normals: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
		for v in points.size():
			var n := (spots[i].basis * normals[v]).normalized()
			var seen := 0
			if n.dot(sun) > -0.35:
				query.from = spots[i] * points[v] + n * 0.35 + sun * 0.25
				for r in rays:
					query.to = query.from + r
					seen += int(space.intersect_ray(query).is_empty())
			bytes.append(seen * 255 / rays.size())
	var count := bytes.size()
	bytes.resize(ceili(count / float(WIDTH)) * WIDTH)
	var image := Image.create_from_data(WIDTH, bytes.size() / WIDTH, false, Image.FORMAT_L8, bytes)
	image.save_png(OUT)
	print("landmark sun: %d vertices, %s" % [count, image.get_size()])
	source.free()
	quit()


func _add_dunes(world: Node3D) -> void:
	var image := (load(DATA + "height.png") as Texture2D).get_image()
	var size := image.get_width()
	var raw := image.get_data()
	var pixel := raw.size() / (size * size)
	var heights := PackedFloat32Array()
	heights.resize(size * size)
	for i in size * size:
		heights[i] = ((raw[i * pixel] * 256.0 + raw[i * pixel + 1]) * 0.005 - 60.0) * 0.5
	var shape := HeightMapShape3D.new()
	shape.map_width = size
	shape.map_depth = size
	shape.map_data = heights
	# Texel i stands at i * 2 - 2048, the shape is centred on (size - 1) / 2.
	var middle := (size - 1) - 2048.0
	_add(
		world, shape, Transform3D(Basis.from_scale(Vector3.ONE * 2.0), Vector3(middle, 0.0, middle))
	)


func _add(world: Node3D, shape: Shape3D, at: Transform3D) -> void:
	var body := StaticBody3D.new()
	var part := CollisionShape3D.new()
	part.shape = shape
	part.transform = at
	body.add_child(part)
	world.add_child(body)
