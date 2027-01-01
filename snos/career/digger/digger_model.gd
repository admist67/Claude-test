class_name DiggerModel
extends Node3D
## The brigade's excavator. Shows which of its parts have been mended, can hold its arm in any pose
## and run its tracks: every joint is a node with its origin in the pin, see art/digger.py.

## Part of Digger -> the nodes it is about.
const NODES: Dictionary[StringName, Array] = {
	&"engine": ["house", "bonnet", "bay"],
	&"track":
	["base", "track_left", "track_right", "track_lying", "sprocket_left", "sprocket_right"],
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
	&"blade": ["blade"],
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
	&"engine": ["bay"], &"track": ["track_lying", "crib_left"], &"boom": ["torn"]
}
const AFTER: Dictionary[StringName, Array] = {
	&"engine": [],
	&"track": ["track_left"],
	&"boom": ["hoses"],
	&"bucket": [],
	&"blade": ["blade"],
}
## Degrees of the house, the boom, the stick and the bucket, each against the one that holds it.
const RAISED := Vector4(-14, 43, -118, -28)
const TIED := Vector4(-6, 16.4, -116, -20)
const ON_BUCKET := Vector4(-6, 25, -122, -34)
const BONNET_OPEN := 62.0
## The bucket that is not on the stick lies beside the machine.
const DROPPED := Vector3(-2.3, 0.62, -3.9)
## Metres: from the stick to the eye of the bucket's ram, from there to the bucket, and its ear.
const LINK := 0.30
const YOKE := 0.34
const EAR := Vector3(0, 0.30, 0.02)
## A running track: its shoes, how high the axles are, their radius and how far in front of the
## middle and behind it they stand, and how much the upper side hangs through between the rollers.
const SHOES := 51
const AXLE := 0.405
const WHEEL := 0.36
const LONG := 1.42
const SAG := 0.05
const GAUGE := 1.0
## Pictures of a track that moves on by one shoe.
const PHASES := 6
## Lie in the shadow of something bigger: what they throw themselves nobody misses.
const SMALL: Array[String] = [
	"sprocket_left",
	"sprocket_right",
	"teeth",
	"link",
	"yoke",
	"hoses",
	"lash",
	"boom_left_tube",
	"boom_left_rod",
	"boom_right_tube",
	"boom_right_rod",
	"stick_tube",
	"stick_rod",
	"bucket_tube",
	"bucket_rod",
]

var _parts: Dictionary[String, Node3D] = {}
var _homes: Dictionary[String, Transform3D] = {}
## Left and right, once they run: the shoes, and how far each track has gone.
var _tracks: Array[MultiMesh] = []
var _gone := PackedFloat32Array([0.0, 0.0])
var _phases: Array[PackedFloat32Array] = []
var _pitch := 0.0


## `source` may be a leaner model with the same joints.
func _init(source: PackedScene = preload("res://career/digger/digger.glb")) -> void:
	var model: Node3D = source.instantiate()
	add_child(model)
	for node: Node3D in model.find_children("*", "Node3D", true, false):
		_parts[node.name] = node
		_homes[node.name] = node.transform
	_parts["shoe"].visible = false
	_parts["lash"].visible = false


## Everything from the rusty wreck to the machine ready for work.
func show_state(mended: Array[StringName]) -> void:
	for part in NODES:
		var done := part in mended
		for title: String in NODES[part]:
			_dress(_parts[title], done)
		for title: String in BEFORE.get(part, []):
			_parts[title].visible = not done
		for title: String in AFTER[part]:
			_parts[title].visible = done
	for title: String in ["crib_arm", "crib_left"]:
		_dress(_parts[title], false)
	_parts["bonnet"].rotation.x = 0.0 if &"engine" in mended else deg_to_rad(BONNET_OPEN)
	var hung := &"bucket" in mended
	var works := &"boom" in mended
	pose(RAISED if works else ON_BUCKET if hung else TIED)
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


## Ready to drive: nothing props it up or lies about, the shoes of the tracks can run, and an arm
## that has no strength of its own is tied up.
func set_going(mended: Array[StringName]) -> void:
	show_state(mended)
	for title: String in ["crib_arm", "crib_left", "track_lying", "track_left", "track_right"]:
		_parts[title].visible = false
	_parts["bucket"].visible = &"bucket" in mended
	_parts["lash"].visible = not &"boom" in mended
	_parts["torn"].visible = false
	for title in SMALL:
		(_parts[title] as GeometryInstance3D).cast_shadow = (
			GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		)
	if not &"boom" in mended:
		pose(TIED * Vector4(0, 1, 1, 1))
	_lay_phases()
	var shoe := (_parts["shoe"] as MeshInstance3D).mesh
	for side: float in [-GAUGE, GAUGE]:
		var many := MultiMesh.new()
		many.transform_format = MultiMesh.TRANSFORM_3D
		many.mesh = shoe
		many.instance_count = SHOES
		many.buffer = _phases[0]
		var view := MultiMeshInstance3D.new()
		view.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
		view.multimesh = many
		view.material_override = SurfaceLibrary.held("digger_steel")
		view.set_instance_shader_parameter(&"in_front", 0.0)
		view.position.x = side
		_parts["base"].add_child(view)
		_tracks.append(many)


## The tracks go on by so many metres, forwards or back.
func roll(left: float, right: float) -> void:
	for side in 2:
		var by := left if side == 0 else right
		if by == 0.0:
			continue
		var was := _phase_of(side)
		_gone[side] = _gone[side] + by
		if _phase_of(side) != was:
			_tracks[side].buffer = _phases[_phase_of(side)]
		_parts["sprocket_right" if side else "sprocket_left"].rotation.x = -_gone[side] / WHEEL


func _phase_of(side: int) -> int:
	return int(fposmod(_gone[side], _pitch) / _pitch * PHASES) % PHASES


## The line of a track lies in its middle: below to the front, round the wheel and back above.
func _lay_phases() -> void:
	var line := PackedVector2Array()  # forwards and up
	for i in 20:
		line.append(Vector2(LONG * (i / 10.0 - 1.0), AXLE - WHEEL))
	for i in 12:
		line.append(Vector2(LONG, AXLE) + Vector2.from_angle(deg_to_rad(15.0 * i - 90.0)) * WHEEL)
	for i in 20:
		var hangs := SAG * pow(sin(TAU * i / 20.0), 2.0)
		line.append(Vector2(LONG * (1.0 - i / 10.0), AXLE + WHEEL - hangs))
	for i in 12:
		line.append(Vector2(-LONG, AXLE) + Vector2.from_angle(deg_to_rad(15.0 * i + 90.0)) * WHEEL)
	var curve := Curve2D.new()
	for at in line:
		curve.add_point(at)
	curve.add_point(line[0])
	var length := curve.get_baked_length()
	_pitch = length / SHOES
	for phase in PHASES:
		var rows := PackedFloat32Array()
		for i in SHOES:
			# Forwards the shoes on the ground stay behind.
			var far := fposmod((i - phase / float(PHASES)) * _pitch, length)
			var at := curve.sample_baked(far)
			var way := (curve.sample_baked(fposmod(far + 0.05, length)) - at).normalized()
			var out := Vector3(0, -way.x, -way.y)
			var back := Vector3(0, -way.y, way.x)
			var side := out.cross(back)
			rows.append_array([side.x, out.x, back.x, 0.0])
			rows.append_array([side.y, out.y, back.y, at.y])
			rows.append_array([side.z, out.z, back.z, -at.x])
		_phases.append(rows)


## Where a joint is, in the space of the whole machine.
func joint(title: String) -> Transform3D:
	return _in_model(_parts[title])


func part(title: String) -> Node3D:
	return _parts[title]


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
