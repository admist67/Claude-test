class_name FarView
extends Node3D
## What is seen beyond the fence and never reached: two other works in the haze, the power line that
## feeds the yard, and the rails going on. A few meshes without colliders.

const HAZE := "res://maps/factory/far_works.gdshader"
const LINE := preload("res://maps/village/wire.gdshader")
## Distance between two wires' points along a span.
const SPAN_PARTS := 8
const GAUGE := 0.76
const RAILS_TO := -190.0
const SLEEPERS := 90
const SLEEPER := Vector3(2.5, 0.14, 0.24)
## Works: [x, z of the middle, degrees], then what stands there: boxes [x, z, width, depth, height],
## stacks and towers [x, z, radius at the foot, at the top, height].
const WORKS := [
	{
		"at": [-96.0, -168.0, 24],
		"boxes":
		[
			[-30, 0, 34, 14, 13],
			[-8, 4, 16, 12, 22],
			[14, -2, 30, 16, 10],
			[12, 4, 8, 8, 27],
			[40, 0, 20, 12, 15],
		],
		"towers": [[-40, -8, 2.2, 1.2, 52], [-22, -10, 2.0, 1.1, 44], [30, -8, 11, 7.5, 34]],
	},
	{
		"at": [150.0, -112.0, -52],
		"boxes":
		[
			[-26, 0, 20, 12, 18],
			[-8, 0, 9, 10, 31],
			[10, 3, 26, 12, 12],
			[32, -2, 14, 12, 20],
		],
		"towers":
		[
			[22, -9, 1.9, 1.0, 46],
			[-14, 9, 3.2, 3.2, 24],
			[-6.8, 9, 3.2, 3.2, 24],
			[0.4, 9, 3.2, 3.2, 24],
		],
	},
]
## Feet of the pylons outside, from the yard to the horizon.
const PYLONS: Array[Vector2] = [
	Vector2(-52, -78), Vector2(-60, -112), Vector2(-68, -146), Vector2(-76, -180)
]
const PYLON_TALL := 14.0
const PYLON_WIDE := 1.5
const ARMS := [[10.6, 2.6], [12.6, 1.9]]


## `ends` are where the wires leave the last pylon of the yard.
func _init(ends: Array[Vector3]) -> void:
	_add(_make_works(), HAZE)
	_add(_make_line(ends), "")
	_add(_make_rails(), "rust")
	_add(_make_sleepers(), "log_dark")


func _add(mesh: ArrayMesh, look: String) -> void:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if look and not look.begins_with("res:"):
		node.material_override = SurfaceLibrary.solid(look)
	else:
		var material := ShaderMaterial.new()
		material.shader = load(look) if look else LINE
		node.material_override = material
	add_child(node)


func _make_works() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for works: Dictionary in WORKS:
		var turn := Basis(Vector3.UP, deg_to_rad(works.at[2]))
		var space := Transform3D(turn, Vector3(works.at[0], 0, works.at[1]))
		for box: Array in works.boxes:
			var mesh := BoxMesh.new()
			mesh.size = Vector3(box[2], box[4], box[3])
			tool.append_from(mesh, 0, space * _at(box[0], box[4] * 0.5, box[1]))
		for tower: Array in works.towers:
			var mesh := CylinderMesh.new()
			mesh.radial_segments = 12
			mesh.rings = 0
			mesh.bottom_radius = tower[2]
			mesh.top_radius = tower[3]
			mesh.height = tower[4]
			tool.append_from(mesh, 0, space * _at(tower[0], tower[4] * 0.5, tower[1]))
	return tool.commit()


func _at(x: float, y: float, z: float) -> Transform3D:
	return Transform3D(Basis.IDENTITY, Vector3(x, y, z))


## Pylons and wires alike are drawn as strips that never get thinner than a pixel.
func _make_line(ends: Array[Vector3]) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var from := ends
	for foot in PYLONS:
		_draw_pylon(tool, Vector3(foot.x, 0, foot.y))
		var tips := _tips(foot)
		for i in tips.size():
			_draw_wire(tool, from[i % from.size()], tips[i])
		from = tips
	return tool.commit()


func _tips(foot: Vector2) -> Array[Vector3]:
	var list: Array[Vector3] = []
	for arm: Array in ARMS:
		for side: float in [-1.0, 1.0]:
			list.append(Vector3(foot.x + side * arm[1], arm[0] - 0.7, foot.y))
	return list


func _draw_pylon(tool: SurfaceTool, foot: Vector3) -> void:
	var wide := func(high: float) -> float: return lerpf(PYLON_WIDE, 0.25, high / PYLON_TALL)
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
		var other := Vector2(-corner.y, corner.x)
		_draw_bar(tool, foot, corner, 0.0, corner, PYLON_TALL, wide, 0.07)
		var high := 0.0
		for i in 6:
			var next := high + 3.0 - i * 0.22
			_draw_bar(tool, foot, corner, high, other, next, wide, 0.035)
			high = next
	for arm: Array in ARMS:
		var tip := Vector3(arm[1], 0, 0)
		for side: float in [-1.0, 1.0]:
			var end: Vector3 = foot + tip * side + Vector3.UP * arm[0]
			_strip(tool, foot + Vector3.UP * (arm[0] as float), end, 0.05)
			_strip(tool, foot + Vector3.UP * (arm[0] + 0.7), end, 0.04)
			_strip(tool, end, end + Vector3.DOWN * 0.7, 0.05)


func _draw_bar(
	tool: SurfaceTool,
	foot: Vector3,
	low: Vector2,
	from: float,
	high: Vector2,
	to: float,
	wide: Callable,
	thick: float
) -> void:
	var a := low * (wide.call(from) as float) * 0.5
	var b := high * (wide.call(to) as float) * 0.5
	_strip(tool, foot + Vector3(a.x, from, a.y), foot + Vector3(b.x, to, b.y), thick)


func _draw_wire(tool: SurfaceTool, from: Vector3, to: Vector3) -> void:
	var last := from
	for i in SPAN_PARTS:
		var part := (i + 1) / float(SPAN_PARTS)
		var at := from.lerp(to, part) + Vector3.DOWN * 4.0 * 1.4 * part * (1.0 - part)
		_strip(tool, last, at, 0.0)
		last = at


## The shader spreads the strip across the view: UV.x is the side, UV.y how much thicker it is.
func _strip(tool: SurfaceTool, from: Vector3, to: Vector3, thick: float) -> void:
	tool.set_normal((to - from).normalized())
	for corner: Array in [
		[from, -1.0], [from, 1.0], [to, -1.0], [from, 1.0], [to, 1.0], [to, -1.0]
	]:
		tool.set_uv(Vector2(corner[1], thick))
		tool.add_vertex(corner[0])


func _make_rails() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var from := FactoryLayout.YARD.position.y - 1.0
	for side: float in [-GAUGE, GAUGE]:
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.07, 0.16, from - RAILS_TO)
		var middle := (from + RAILS_TO) * 0.5
		tool.append_from(mesh, 0, _at(FactoryLayout.TRACK_X + side, 0.15, middle))
	return tool.commit()


## As far as one can tell them apart.
func _make_sleepers() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var mesh := BoxMesh.new()
	mesh.size = SLEEPER
	for i in SLEEPERS:
		var z := FactoryLayout.YARD.position.y - 1.0 - i * 0.6
		tool.append_from(mesh, 0, _at(FactoryLayout.TRACK_X, 0.03, z))
	return tool.commit()
