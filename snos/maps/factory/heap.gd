class_name Heap
extends StaticBody3D
## A mound of clay or sand, washed by the rain. It does not break; one can walk up.

const RINGS := 11
const SIDES := 30
const TILE := 2.08
## How deep below the ground its rim is, so that the edge is torn and not a circle.
const SUNK := 0.12

var _radius := 0.0
var _height := 0.0
var _lumps := FastNoiseLite.new()


func _init(radius: float, height: float, surface: String) -> void:
	_radius = radius
	_height = height
	_lumps.seed = roundi(radius * 100.0)
	_lumps.frequency = 0.35
	collision_layer = Demolition.GROUND_LAYER
	collision_mask = 0
	var mesh := _make_mesh()
	mesh.surface_set_material(0, SurfaceLibrary.solid(surface))
	var view := MeshInstance3D.new()
	view.mesh = mesh
	add_child(view)
	var shape := CollisionShape3D.new()
	shape.shape = mesh.create_trimesh_shape()
	add_child(shape)


func _make_mesh() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(0)
	for ring in RINGS + 1:
		for side in SIDES:
			var at := _point(ring / float(RINGS), TAU * side / SIDES)
			tool.set_uv(Vector2(at.x, at.z) / TILE)
			tool.add_vertex(at)
	for ring in RINGS:
		for side in SIDES:
			var next := (side + 1) % SIDES
			var a := ring * SIDES + side
			var b := ring * SIDES + next
			for corner: int in [a, a + SIDES, b, b, a + SIDES, b + SIDES]:
				tool.add_index(corner)
	tool.generate_normals()
	tool.generate_tangents()
	return tool.commit()


## `out` is 0 on the top and 1 at the rim.
func _point(out: float, angle: float) -> Vector3:
	var way := Vector3(cos(angle), 0, sin(angle))
	var reach := _radius * (1.0 + 0.16 * _lumps.get_noise_2dv(Vector2(way.x, way.z) * 6.0))
	var at := way * reach * out
	var slope := 1.0 - out
	var rounded := slope + 0.06 * (1.0 - exp(-slope * 9.0)) - 0.16 * slope * slope
	var rill := 0.5 + 0.5 * sin(angle * 9.0 + 3.0 * _lumps.get_noise_2d(at.x, at.z))
	var washed := rill * rill * 0.09 * sin(PI * out)
	var lumps := 0.07 * _lumps.get_noise_2d(at.x * 3.0, at.z * 3.0) * smoothstep(0.0, 0.3, slope)
	at.y = _height * (rounded / 0.9 - washed + lumps) - SUNK * smoothstep(0.8, 1.0, out)
	return at
