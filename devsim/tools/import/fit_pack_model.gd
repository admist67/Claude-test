@tool
extends EditorScenePostImport
## Fits a pack model to the game on import (rules in data/import_packs.json):
## meters, pivot at the bottom center, palette materials, a box collider, looping clips.

const PACKS := "res://data/import_packs.json"
const MATERIALS := "res://assets/materials/"


func _post_import(scene: Node) -> Object:
	var src := get_source_file()
	var packs: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(PACKS))
	var pack := {}
	for dir: String in packs:
		if src.begins_with(dir):
			pack = packs[dir]
	if pack.is_empty() or not scene is Node3D:
		return scene
	var root := scene as Node3D
	var rules: Dictionary = pack.get("files", {}).get(src.get_file().get_basename(), {})
	var mats: Dictionary = pack.get("materials", {}).duplicate()
	mats.merge(rules.get("materials", {}), true)
	_recolor(root, mats, src)
	_fit(root, float(rules.get("scale", pack.get("scale", 1.0))))
	if rules.get("no_shadow", false):
		for mi: MeshInstance3D in _meshes(root):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if rules.get("collide", false):
		_add_box(root)
	_loop_clips(root, pack.get("loop", []))
	return scene


func _meshes(root: Node) -> Array[Node]:
	return root.find_children("*", "MeshInstance3D", true, false)


func _to_root(n: Node, root: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	while n != root and n is Node3D:
		t = (n as Node3D).transform * t
		n = n.get_parent()
	return t


func _aabb(root: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for mi: MeshInstance3D in _meshes(root):
		var a := _to_root(mi, root) * mi.get_aabb()
		box = a if first else box.merge(a)
		first = false
	return box


func _fit(root: Node3D, s: float) -> void:
	var bb := _aabb(root)
	var pivot := Vector3(bb.get_center().x, bb.position.y, bb.get_center().z)
	var fit := Transform3D(Basis.from_scale(Vector3.ONE * s), -pivot * s)
	for c in root.get_children():
		if c is Node3D:
			(c as Node3D).transform = fit * (c as Node3D).transform


func _recolor(root: Node3D, mats: Dictionary, src: String) -> void:
	for mi: MeshInstance3D in _meshes(root):
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i)
			var nm := m.resource_name if m else ""
			# Blender adds ".001" to duplicate names: "Wood.005" falls back to "Wood"
			var base := nm.get_slice(".", 0) if nm.get_slice(".", 1).is_valid_int() else nm
			var key: String = mats.get(nm, mats.get(base, mats.get("*", "")))
			if key.is_empty():
				push_warning("%s: material '%s' has no palette key" % [src, nm])
				continue
			mi.mesh.surface_set_material(i, load(MATERIALS + key + ".tres"))


func _add_box(root: Node3D) -> void:
	var bb := _aabb(root)
	var body := StaticBody3D.new()
	body.name = "Collider"
	var shape := CollisionShape3D.new()
	shape.shape = BoxShape3D.new()
	(shape.shape as BoxShape3D).size = bb.size
	shape.position = bb.get_center()
	body.add_child(shape)
	root.add_child(body)
	body.owner = root
	shape.owner = root


func _loop_clips(root: Node3D, tokens: Array) -> void:
	if tokens.is_empty():
		return
	for ap: AnimationPlayer in root.find_children("*", "AnimationPlayer", true, false):
		for lib_name in ap.get_animation_library_list():
			var lib := ap.get_animation_library(lib_name)
			for anim_name in lib.get_animation_list():
				for t: String in tokens:
					if t in String(anim_name):
						lib.get_animation(anim_name).loop_mode = Animation.LOOP_LINEAR
