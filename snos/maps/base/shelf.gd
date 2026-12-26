class_name BaseShelf
extends RefCounted
## How the tools hang on their rack and the trophies on their wall. The front of a board looks to
## +Z, X runs along it, Y up from the ground. tools/draw_chalk.gd draws the outlines from this too.

const MODELS := preload("res://maps/base/things.glb")
## Lean copies of the models of the tools, without hands; art/base_thin.py makes them.
const TOOL_MODELS := preload("res://maps/base/tools.glb")
## Height of the ledge under the board of the rack.
const LEDGE := 1.0
const OFF_BOARD := 0.012
## Models of a tool as [model, turn], or [model, turn, place beside the first one]. The turn is in
## degrees: around the view, forward, and the one that shows its side. `at` is the middle of all;
## those without a height stand on the ledge.
const TOOLS: Dictionary[StringName, Dictionary] = {
	&"beacon": {"at": Vector2(-1.82, 2.12), "parts": [["beacon_bomb", Vector3(0, 0, 90)]]},
	&"rocket": {"at": Vector2(-0.34, 2.14), "parts": [["rocket_launcher", Vector3(0, 0, 90)]]},
	&"hammer": {"at": Vector2(0.80, 2.14), "parts": [["hammer_hammer", Vector3(82, 0, 90)]]},
	&"cannon": {"at": Vector2(1.98, 2.10), "parts": [["cannon_cannon", Vector3(0, 0, -90)]]},
	&"breaker": {"at": Vector2(-2.18, 1.46), "parts": [["breaker_breaker", Vector3(0, 0, 90)]]},
	&"saw": {"at": Vector2(-1.06, 1.42), "parts": [["saw_chainsaw", Vector3(0, 0, -90)]]},
	&"disc": {"at": Vector2(-0.06, 1.44), "parts": [["disc_launcher", Vector3(90, 90, 0)]]},
	&"winch": {"at": Vector2(0.80, 1.44), "parts": [["winch_winch", Vector3(0, 0, -90)]]},
	&"charge":
	{
		"at": Vector2(1.50, 1.42),
		"parts":
		[
			["charge_charge", Vector3(0, 90, 0)],
			["charge_remote", Vector3(-12, 0, 0), Vector3(0.18, 0.02, 0)],
		]
	},
	&"barrel": {"at": Vector2(2.28, 0), "parts": [["barrel_barrel", Vector3(0, 0, 20)]]},
}
## Where the trophies are, and the plates with the numbers of their orders.
const TROPHIES: Dictionary[StringName, Dictionary] = {
	&"shed": {"at": Vector2(-4.18, 0), "number": Vector2(-4.18, 2.24)},
	&"birches": {"at": Vector2(-2.98, 0), "number": Vector2(-2.98, 1.72)},
	&"izba": {"at": Vector2(-1.62, 1.50), "number": Vector2(-1.62, 0.46)},
	&"fences": {"at": Vector2(0.04, 1.56), "number": Vector2(0.04, 0.58)},
	&"barn": {"at": Vector2(1.36, 2.06), "number": Vector2(1.98, 2.06)},
	&"tower": {"at": Vector2(1.36, 0.98), "number": Vector2(1.98, 0.62)},
	&"chain": {"at": Vector2(3.36, 0), "number": Vector2(3.36, 1.08)},
	&"houses": {"at": Vector2(3.30, 1.94), "number": Vector2(4.42, 1.94)},
	&"tractor": {"at": Vector2(6.90, 0), "number": Vector2(4.42, 0.90)},
}
## The tractor is no thing for a wall: it stands beside, and its outline is on the ground.
const TRACTOR := &"tractor"
const TRACTOR_PLACE := Vector3(6.90, 0, 1.6)
const TRACTOR_TURN := -58.0
const TRACTOR_SIZE := Vector3(1.6, 1.7, 2.6)
## What of the wall may be written on: nobody draws with chalk on air.
const BOARD := Rect2(-4.8, 0.33, 9.6, 2.36)

static var _sheets: Dictionary[PackedScene, Node3D] = {}


## The models are only kept while the yard is there.
static func put_away() -> void:
	for sheet: Node3D in _sheets.values():
		sheet.free()
	_sheets.clear()


## One part of maps/base/things.glb, dressed.
static func part(title: String) -> MeshInstance3D:
	return _copy(MODELS, title)


static func _copy(from: PackedScene, title: String) -> MeshInstance3D:
	if not _sheets.has(from):
		_sheets[from] = from.instantiate()
		SurfaceLibrary.dress(_sheets[from])
	return _sheets[from].get_node(title).duplicate()


static func tool(id: StringName) -> Node3D:
	var thing := Node3D.new()
	var spec := TOOLS[id]
	for spot: Array in spec.parts:
		var model := _copy(TOOL_MODELS, spot[0])
		var turn: Vector3 = spot[1] * (PI / 180.0)
		model.basis = (
			Basis(Vector3.BACK, turn.x) * Basis(Vector3.RIGHT, turn.y) * Basis(Vector3.UP, turn.z)
		)
		if spot.size() > 2:
			model.position = spot[2]
		thing.add_child(model)
	var box := box_of(thing)
	var at: Vector2 = spec.at
	var middle := box.get_center()
	var low := box.position.y - LEDGE if at.y == 0.0 else middle.y - at.y
	for model: Node3D in thing.get_children():
		model.position -= Vector3(middle.x - at.x, low, box.position.z - OFF_BOARD)
	return thing


## Every one but the tractor, which is a whole building.
static func trophy(order: StringName) -> Node3D:
	var thing := Node3D.new()
	var at: Vector2 = TROPHIES[order].at
	var piece := part("t_" + order)
	piece.position = Vector3(at.x, at.y, 0)
	thing.add_child(piece)
	return thing


static func tractor_place() -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(TRACTOR_TURN)), TRACTOR_PLACE)


static func box_of(thing: Node3D) -> AABB:
	var box := AABB()
	for piece: MeshInstance3D in thing.find_children("*", "MeshInstance3D", true, false):
		var at := Transform3D.IDENTITY
		var here: Node = piece
		while here != thing:
			at = (here as Node3D).transform * at
			here = here.get_parent()
		var own := at * piece.mesh.get_aabb()
		box = own if box.size == Vector3.ZERO else box.merge(own)
	return box
