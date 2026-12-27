extends SceneTree
## Draws the chalk outlines of every tool on the rack and every trophy on its wall, from their real
## silhouettes as BaseShelf hangs them, and writes them to maps/base/chalk.scn, a node for each:
##   draw_chalk.gd (with a picture, not --headless). Again after a model or its place has changed.

const TO := "res://maps/base/chalk.scn"
## Pixels per metre, and metres between a thing and the line round it.
const FINE := 160.0
const AWAY := 0.022
const WIDE := 0.017
const STEP := 0.05
const OFF := 0.007

var _random := RandomNumberGenerator.new()
var _view := SubViewport.new()
var _camera := Camera3D.new()


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	_random.seed = 5
	_view.transparent_bg = true
	_view.own_world_3d = true
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(_view)
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_view.add_child(_camera)
	var sheet := Node3D.new()
	sheet.name = "Chalk"
	for id in BaseShelf.TOOLS:
		var top := Rect2(-2.8, BaseShelf.LEDGE + 0.004, 5.6, 1.45)
		_keep(sheet, String(id), await _outline(BaseShelf.tool(id), false), top, false)
	for order in Career.orders():
		var flat := order.id == BaseShelf.TRACTOR
		var thing := _tractor() if flat else BaseShelf.trophy(order.id)
		var lines := await _outline(thing, flat)
		var board: Rect2 = BaseShelf.WALLS[order.map].board
		_keep(sheet, String(order.id), lines, Rect2(-20, -20, 40, 40) if flat else board, flat)
	var scene := PackedScene.new()
	scene.pack(sheet)
	print("| chalk: %s" % error_string(ResourceSaver.save(scene, TO, ResourceSaver.FLAG_COMPRESS)))
	OS.kill(OS.get_process_id())


func _tractor() -> Node3D:
	var plan := Blueprint.skin("tractor")
	ShardCanvas.make_meshes(plan)
	var thing := Node3D.new()
	var piece := MeshInstance3D.new()
	piece.mesh = plan.meshes[Vector2i(0, ShardCanvas.WHOLE)]
	piece.transform = BaseShelf.tractor_place()
	thing.add_child(piece)
	return thing


## What one sees of the thing from the front, or from above, as polygons in metres.
func _outline(thing: Node3D, from_above: bool) -> Array[PackedVector2Array]:
	_view.add_child(thing)
	var black := StandardMaterial3D.new()
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	for piece: MeshInstance3D in thing.find_children("*", "MeshInstance3D", true, false):
		piece.material_override = black
	var box := BaseShelf.box_of(thing).grow(0.12)
	var size := Vector2(box.size.x, box.size.z if from_above else box.size.y)
	var middle := box.get_center()
	_view.size = Vector2i((size * FINE).ceil())
	size = Vector2(_view.size) / FINE
	_camera.size = size.y
	if from_above:
		_camera.look_at_from_position(middle + Vector3.UP * 8.0, middle, Vector3.FORWARD)
	else:
		_camera.look_at_from_position(middle + Vector3.BACK * 8.0, middle)
	for i in 3:
		await RenderingServer.frame_post_draw
	var map := BitMap.new()
	map.create_from_image_alpha(_view.get_texture().get_image(), 0.5)
	var all := Rect2i(Vector2i.ZERO, _view.size)
	map.grow_mask(roundi(AWAY * FINE), all)
	var lines: Array[PackedVector2Array] = []
	for polygon in map.opaque_to_polygons(all, 1.2):
		var line := PackedVector2Array()
		for point in polygon:
			var at := (point / Vector2(_view.size) - Vector2(0.5, 0.5)) * size
			var depth := middle.z + at.y if from_above else middle.y - at.y
			line.append(Vector2(middle.x + at.x, depth))
		if line.size() > 5:
			lines.append(line)
	thing.free()
	return lines


func _keep(
	sheet: Node3D, title: String, lines: Array[PackedVector2Array], board: Rect2, flat: bool
) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for line in lines:
		_draw(tool, line, board, flat)
	tool.index()
	tool.generate_tangents()
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = tool.commit()
	sheet.add_child(node)
	node.owner = sheet
	print(
		(
			"| %s: %d lines, %d triangles"
			% [title, lines.size(), tool.commit_to_arrays()[Mesh.ARRAY_INDEX].size() / 3]
		)
	)


## A line by hand: it wavers, gets thinner and thicker and is lifted off now and then.
func _draw(tool: SurfaceTool, line: PackedVector2Array, board: Rect2, flat: bool) -> void:
	var points := PackedVector2Array()
	for i in line.size():
		var next := line[(i + 1) % line.size()]
		var count := maxi(1, roundi(line[i].distance_to(next) / STEP))
		for k in count:
			points.append(line[i].lerp(next, k / float(count)))
	var count := points.size()
	var edges: Array[Vector2] = []
	var lifted := _random.randi_range(7, 16)
	for i in count + 1:
		var way := (points[(i + 1) % count] - points[(i - 1 + count) % count]).normalized()
		var side := way.orthogonal() * WIDE * _random.randf_range(0.32, 0.62)
		var at := points[i % count] + way.orthogonal() * _random.randf_range(-0.003, 0.003)
		edges.append(at - side)
		edges.append(at + side)
	for i in count:
		lifted -= 1
		if lifted < 0:
			lifted = _random.randi_range(9, 24)
		var quad: Array[Vector2] = [
			edges[i * 2], edges[i * 2 + 1], edges[i * 2 + 3], edges[i * 2 + 2]
		]
		var across := (quad[1] - quad[0]).cross(quad[2] - quad[0])
		if (across > 0.0) != flat:
			quad.reverse()
		if lifted == 0 or quad.any(func(at: Vector2) -> bool: return not board.has_point(at)):
			continue
		for corner: int in [0, 1, 2, 0, 2, 3]:
			var at := quad[corner]
			tool.set_color(Color.WHITE)
			tool.set_normal(Vector3.UP if flat else Vector3.BACK)
			tool.set_uv(at)
			tool.add_vertex(Vector3(at.x, OFF, at.y) if flat else Vector3(at.x, at.y, OFF))
