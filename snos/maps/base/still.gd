class_name Still
extends Node3D
## Many things that never move, drawn as one mesh with one surface for all looks that share their
## textures, and one more that nobody sees and that only throws the shadow. A yard full of things
## costs as many draw calls as it has pictures.

const NO_SHADOW: Array[String] = ["glass", "leaves"]

## Surface -> another one that looks like it from afar: fewer draw calls.
var alike: Dictionary[String, String] = {}
## Of what is drawn: lights choose by them.
var layers := 1

var _tools: Dictionary[Material, SurfaceTool] = {}
var _shade := SurfaceTool.new()
var _is_empty := true
var _jobs := -1
## What has been read once: building -> one LooseMesh, its surfaces in the order of _names.
var _read: Dictionary[String, LooseMesh] = {}
var _names: Dictionary[String, Array] = {}


static func place_in(root: Node3D, node: Node3D) -> Transform3D:
	var at := Transform3D.IDENTITY
	var here: Node = node
	while here != root:
		at = (here as Node3D).transform * at
		here = here.get_parent()
	return at


## Everything a node shows, in the materials it wears.
func add_node(root: Node3D, at: Transform3D, shadow := true) -> void:
	for piece: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if not _is_shown(piece, root):
			continue
		var loose := LooseMesh.new()
		for i in piece.mesh.get_surface_count():
			loose.arrays.append(piece.mesh.surface_get_arrays(i))
		var place := at * place_in(root, piece)
		for i in loose.arrays.size():
			var named := piece.mesh.surface_get_material(i)
			var surface := named.resource_name if named else ""
			var look := piece.get_active_material(i)
			if alike.has(surface):
				look = SurfaceLibrary.solid(alike[surface])
			_add(loose, i, look, place, shadow)


## One flat thing without a shadow.
func add_flat(mesh: Mesh, look: Material, at: Transform3D) -> void:
	_add(mesh, 0, look, at, false)


## A whole building as it stands before anything hits it, `paint` as in ShardCanvas.add(). With a
## `block` that box throws the shadow instead of it.
func add_building(plan: Blueprint, paint: Dictionary, at: Transform3D, block := AABB()) -> void:
	if not _read.has(plan.name):
		var loose := LooseMesh.new()
		_names[plan.name] = []
		for surface: Dictionary in plan.surfaces:
			if surface.kind == "whole":
				loose.arrays.append(plan.surface_arrays(surface.key))
				_names[plan.name].append([surface.surface, int(surface.cluster)])
		_read[plan.name] = loose
	for i in _names[plan.name].size():
		var surface: String = _names[plan.name][i][0]
		surface = paint.get(surface, surface)
		surface = alike.get(surface, surface)
		var shadow: bool = _names[plan.name][i][1] == 0 and surface not in NO_SHADOW
		shadow = shadow and not block.has_volume()
		_add(_read[plan.name], i, SurfaceLibrary.solid(surface), at, shadow)
	if block.has_volume():
		add_shade(block.size, at.translated_local(block.get_center()))


## Only the shadow of a box.
func add_shade(size: Vector3, at: Transform3D) -> void:
	var box := BoxMesh.new()
	box.size = size
	_shade.append_from(box, 0, at)
	_is_empty = false


## Call once after the last add(). The sums are done beside the frames, one mesh goes to the
## graphics chip in each.
func finish() -> void:
	var looks := _tools.keys()
	var sheets := []
	sheets.resize(looks.size() + 1)
	var job := func(i: int) -> void:
		var tool: SurfaceTool = _shade if i == looks.size() else _tools[looks[i]]
		if i < looks.size() or not _is_empty:
			sheets[i] = tool.commit_to_arrays()
	_jobs = WorkerThreadPool.add_group_task(job, sheets.size())
	while not WorkerThreadPool.is_group_task_completed(_jobs):
		await get_tree().process_frame
	_wait_for_jobs()
	for i in looks.size():
		var arrays: Array = sheets[i]
		arrays[Mesh.ARRAY_CUSTOM0] = null
		_show(arrays, looks[i], GeometryInstance3D.SHADOW_CASTING_SETTING_OFF)
		await get_tree().process_frame
	if not _is_empty:
		var skin := []
		skin.resize(Mesh.ARRAY_MAX)
		skin[Mesh.ARRAY_VERTEX] = sheets[-1][Mesh.ARRAY_VERTEX]
		skin[Mesh.ARRAY_INDEX] = sheets[-1][Mesh.ARRAY_INDEX]
		_show(skin, null, GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY)
	_tools.clear()
	_read.clear()
	_shade.clear()


## The page may be left while the sums are still being done.
func _exit_tree() -> void:
	_wait_for_jobs()


func _wait_for_jobs() -> void:
	if _jobs >= 0:
		WorkerThreadPool.wait_for_group_task_completion(_jobs)
		_jobs = -1


func _show(arrays: Array, look: Material, shadow: GeometryInstance3D.ShadowCastingSetting) -> void:
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = look
	node.cast_shadow = shadow
	node.layers = layers
	node.set_instance_shader_parameter(&"in_front", 0.0)
	add_child(node)


func _add(mesh: Mesh, surface: int, look: Material, at: Transform3D, shadow: bool) -> void:
	var mix := MixedLook.of(look)
	if mix:
		mesh = _numbered(mesh, surface, mix.number(look))
		surface = 0
		look = mix.material
	if not _tools.has(look):
		_tools[look] = SurfaceTool.new()
	_tools[look].append_from(mesh, surface, at)
	if shadow:
		_shade.append_from(mesh, surface, at)
		_is_empty = false


## The same surface with the line of its look in the second UV.
static func _numbered(mesh: Mesh, surface: int, line: int) -> LooseMesh:
	var arrays := mesh.surface_get_arrays(surface)
	var lines := PackedVector2Array()
	lines.resize((arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
	lines.fill(Vector2(line, 0))
	arrays[Mesh.ARRAY_TEX_UV2] = lines
	var made := LooseMesh.new()
	made.arrays.append(arrays)
	return made


static func _is_shown(node: Node3D, root: Node3D) -> bool:
	var at: Node = node
	while at != root:
		if not (at as Node3D).visible:
			return false
		at = at.get_parent()
	return true
