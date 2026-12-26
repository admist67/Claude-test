class_name DiggerModel
extends Node3D
## The brigade's excavator. Shows which of its parts have been mended and can hold its arm in any
## pose: every joint is a node with its origin in the pin, see art/digger.py.

## Part of Digger -> the nodes it is about.
const NODES: Dictionary[StringName, Array] = {
	&"engine": ["house", "bonnet", "bay"],
	&"track": ["base", "track_left", "track_right", "track_lying"],
	&"boom":
	[
		"boom",
		"stick",
		"link",
		"yoke",
		"hoses",
		"torn",
		"boom_left_tube",
		"boom_left_rod",
		"boom_right_tube",
		"boom_right_rod",
		"stick_tube",
		"stick_rod",
		"bucket_tube",
		"bucket_rod",
	],
	&"bucket": ["bucket", "teeth"],
}
## Name in the model -> how it looks before and after. The mended ones shine, so they take the
## shader of the things in the hands.
const LOOKS: Dictionary[String, Array] = {
	"digger": ["digger_old", "digger_new"],
	"digger_steel": ["digger_rust", "digger_steel"],
	"digger_rod": ["digger_rust", "chrome"],
}
## Seen only while the part is missing, and only once it is there.
const BEFORE: Dictionary[StringName, Array] = {
	&"engine": ["bay"], &"track": ["track_lying", "crib_left"], &"boom": ["torn"], &"bucket": []
}
const AFTER: Dictionary[StringName, Array] = {
	&"engine": [], &"track": ["track_left"], &"boom": ["hoses"], &"bucket": []
}
## Degrees of the house, the boom, the stick and the bucket, each against the one that holds it.
const RAISED := Vector4(-14, 43, -118, -28)
const PROPPED := Vector4(-6, 16.4, -116, -20)
const ON_BUCKET := Vector4(-6, 25, -122, -34)
const BONNET_OPEN := 62.0
## The bucket that is not on the stick lies beside the machine.
const DROPPED := Vector3(-2.3, 0.62, -3.9)
## Metres: from the stick to the eye of the bucket's ram, from there to the bucket, and its ear.
const LINK := 0.30
const YOKE := 0.34
const EAR := Vector3(0, 0.30, 0.02)

var _parts: Dictionary[String, Node3D] = {}
var _homes: Dictionary[String, Transform3D] = {}


## `source` may be a leaner model with the same joints.
func _init(source: PackedScene = preload("res://career/digger/digger.glb")) -> void:
	var model: Node3D = source.instantiate()
	add_child(model)
	for node: Node3D in model.find_children("*", "Node3D", true, false):
		_parts[node.name] = node
		_homes[node.name] = node.transform


## Everything from the rusty wreck to the machine ready for work.
func show_state(mended: Array[StringName]) -> void:
	for part in NODES:
		var done := part in mended
		for title: String in NODES[part]:
			_dress(_parts[title], done)
		for title: String in BEFORE[part]:
			_parts[title].visible = not done
		for title: String in AFTER[part]:
			_parts[title].visible = done
	for title: String in ["crib_arm", "crib_left"]:
		_dress(_parts[title], false)
	_parts["bonnet"].rotation.x = 0.0 if &"engine" in mended else deg_to_rad(BONNET_OPEN)
	var hung := &"bucket" in mended
	var works := &"boom" in mended
	pose(RAISED if works else ON_BUCKET if hung else PROPPED)
	_parts["crib_arm"].visible = not works and not hung
	if not works and not hung:
		var tip := _in_model(_parts["bucket"]).origin
		_parts["crib_arm"].transform = Transform3D(_homes["crib_arm"].basis, tip * Vector3(1, 0, 1))
	var bucket := _parts["bucket"]
	bucket.top_level = false
	if not hung:
		var lies := Basis(Vector3.UP, 0.5) * Basis(Vector3.RIGHT, deg_to_rad(-168.0))
		bucket.transform = (
			_in_model(bucket.get_parent()).affine_inverse() * Transform3D(lies, DROPPED)
		)


## Degrees about the ring, then up from straight ahead of what holds the joint.
func pose(angles: Vector4) -> void:
	_parts["house"].rotation.y = deg_to_rad(angles.x)
	_parts["boom"].rotation.x = deg_to_rad(angles.y)
	_parts["stick"].rotation.x = deg_to_rad(angles.z)
	var bucket := _parts["bucket"]
	bucket.transform = _homes["bucket"].rotated_local(Vector3.RIGHT, deg_to_rad(angles.w))
	_move_link(bucket.transform * EAR)
	for name: String in ["boom_left", "boom_right", "stick", "bucket"]:
		_look(_parts[name + "_tube"], _in_model(_parts[name + "_rod"]).origin)
		_look(_parts[name + "_rod"], _in_model(_parts[name + "_tube"]).origin)


## The eye of the ram is where the link and the yoke meet, on the outer side of the stick.
func _move_link(ear: Vector3) -> void:
	var from := _homes["link"].origin
	var way := ear - from
	var apart := clampf(way.length(), absf(LINK - YOKE) + 0.01, LINK + YOKE - 0.01)
	var turn := acos((LINK * LINK + apart * apart - YOKE * YOKE) / (2.0 * LINK * apart))
	_parts["link"].rotation.x = atan2(way.y, -way.z) + turn
	var stick := _in_model(_parts["stick"])
	_look(_parts["yoke"], stick * ear)


## Turns a node about its own X axis until it points at a spot of the model.
func _look(node: Node3D, at: Vector3) -> void:
	var way := _in_model(node.get_parent()).affine_inverse() * at - node.position
	node.rotation.x = atan2(way.y, -way.z)


func _in_model(node: Node3D) -> Transform3D:
	var at := Transform3D.IDENTITY
	while node != self:
		at = node.transform * at
		node = node.get_parent()
	return at


func _dress(node: Node3D, mended: bool) -> void:
	var piece := node as MeshInstance3D
	if piece == null:
		return
	for i in piece.mesh.get_surface_count():
		var surface := piece.mesh.surface_get_material(i).resource_name
		var fresh := mended and LOOKS.has(surface)
		if LOOKS.has(surface):
			surface = LOOKS[surface][int(mended)]
		piece.set_surface_override_material(
			i, SurfaceLibrary.held(surface) if fresh else SurfaceLibrary.solid(surface)
		)
	piece.set_instance_shader_parameter(&"in_front", 0.0)
