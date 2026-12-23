extends GameMap
## Test ground of stage 4: a wall of every material and one simple house.

const GREENERY := "res://maps/village/style/"
const HOUSE_AT := Vector3(-6.6, 0, -8.4)
## Walls stand on an arc round the start: building, angle in degrees, distance.
const WALLS := [
	["test_brick_wall", 6.0, 9.5],
	["test_log_wall", 37.0, 9.5],
	["test_concrete", 68.0, 9.8],
	["test_glass", 99.0, 9.0],
	["test_metal", 128.0, 9.0],
]
const TREES := [
	[0, -19.0, -15.0, 1.0],
	[1, -9.0, -25.0, 1.1],
	[2, 4.0, -23.0, 0.9],
	[0, 15.0, -20.0, 1.0],
	[1, 25.0, -7.0, 1.0],
	[2, 22.0, 9.0, 1.0],
	[0, 9.0, 23.0, 1.1],
	[1, -12.0, 21.0, 1.0],
	[2, -24.0, 4.0, 1.0],
	[0, -33.0, -24.0, 1.2],
	[1, 32.0, -28.0, 1.2],
	[0, 36.0, 21.0, 1.2],
]
const TUFTS := 1500


func build(site: Demolition) -> void:
	_plant()
	site.add_building("test_house", Transform3D(Basis(Vector3.UP, 0.62), HOUSE_AT))
	for wall: Array in WALLS:
		var angle := deg_to_rad(wall[1])
		var at := Vector3(sin(angle), 0, -cos(angle)) * float(wall[2])
		site.add_building(wall[0], Transform3D(Basis(Vector3.UP, -angle), at))


func _plant() -> void:
	for tree: Array in TREES:
		var node: Node3D = load(GREENERY + "tree_%d.glb" % tree[0]).instantiate()
		var turn := Basis(Vector3.UP, tree[1] * 1.7).scaled(Vector3.ONE * tree[3])
		node.transform = Transform3D(turn, Vector3(tree[1], 0, tree[2]))
		add_child(node)
		SurfaceLibrary.dress(node)
	var source: Node3D = load(GREENERY + "grass_0.glb").instantiate()
	var tuft := (source.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	source.free()
	SurfaceLibrary.dress_mesh(tuft)
	var random := RandomNumberGenerator.new()
	random.seed = 7
	var field := MultiMesh.new()
	field.transform_format = MultiMesh.TRANSFORM_3D
	field.mesh = tuft
	field.instance_count = TUFTS
	for i in TUFTS:
		var angle := random.randf() * TAU
		var far := 13.5 + 24.0 * pow(random.randf(), 1.3)
		var turn := Basis(Vector3.UP, random.randf() * TAU)
		var size := random.randf_range(0.6, 1.3)
		var spot := Vector3(sin(angle) * far, 0, cos(angle) * far)
		field.set_instance_transform(i, Transform3D(turn.scaled(Vector3.ONE * size), spot))
	var grass := MultiMeshInstance3D.new()
	grass.multimesh = field
	grass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(grass)
