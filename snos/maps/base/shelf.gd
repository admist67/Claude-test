class_name BaseShelf
extends RefCounted
## How the tools hang on their rack and the trophies on the walls, one wall for each place with
## orders. The front of a board looks to +Z, X runs along it, Y up from the ground.
## tools/draw_chalk.gd draws the outlines from this too.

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
## The walls by the map their trophies come from. The frame stands from the beginning; the boards
## and the lamps are there once the place is open. `lamps` are along the wall, `lamp_at` is their
## foot, `board` is what may be written on: nobody draws with chalk on air. `foot` is the ground it
## takes, `wide` and `high` what one runs into.
const WALLS: Dictionary[StringName, Dictionary] = {
	&"village":
	{
		"frame": "wall",
		"lamps": [-3.2, 0.0, 3.2],
		"lamp_at": Vector2(3.06, -0.12),
		"board": Rect2(-4.8, 0.33, 9.6, 2.36),
		"foot": Rect2(-5, -0.3, 10, 1.4),
		"wide": 9.8,
	},
	&"factory":
	{
		"frame": "wall_factory",
		"boards": "boards_factory",
		"lamps": [-2.2, 0.0, 2.2],
		"lamp_at": Vector2(3.0, 0.05),
		"board": Rect2(-3.66, 0.32, 7.32, 2.30),
		"foot": Rect2(-4.2, -0.3, 8.4, 1.5),
		"wide": 8.4,
	},
	&"site":
	{
		"frame": "wall_site",
		"boards": "boards_site",
		"lamps": [-2.4, 0.0, 2.4],
		"lamp_at": Vector2(3.0, -0.02),
		"board": Rect2(-3.68, 0.32, 7.36, 2.32),
		"foot": Rect2(-3.9, -1.2, 7.8, 2.2),
		"wide": 7.6,
	},
}
const HIGH := 2.8
## Where the trophies are on their walls, and the plates with the numbers of their orders. What one
## runs into is `firm`: its size, and how far its middle is before the wall.
const TROPHIES: Dictionary[StringName, Dictionary] = {
	&"shed": {"at": Vector2(-4.18, 0), "number": Vector2(-4.18, 2.24)},
	&"birches": {"at": Vector2(-2.98, 0), "number": Vector2(-2.98, 1.72)},
	&"izba": {"at": Vector2(-1.62, 1.50), "number": Vector2(-1.62, 0.46)},
	&"fences": {"at": Vector2(0.04, 1.56), "number": Vector2(0.04, 0.58)},
	&"barn": {"at": Vector2(1.36, 2.06), "number": Vector2(1.98, 2.06)},
	&"tower": {"at": Vector2(1.36, 0.98), "number": Vector2(1.98, 0.62)},
	&"chain":
	{
		"at": Vector2(3.36, 0),
		"number": Vector2(3.36, 1.08),
		"firm": [Vector3(1.7, 0.64, 0.74), 0.62],
	},
	&"houses": {"at": Vector2(3.30, 1.94), "number": Vector2(4.42, 1.94)},
	&"tractor": {"at": Vector2(6.90, 0), "number": Vector2(4.42, 0.90)},
	# From the brickworks.
	&"gatehouse":
	{
		"at": Vector2(-3.00, 0),
		"number": Vector2(-3.10, 1.62),
		"firm": [Vector3(0.5, 1.0, 1.0), 0.66],
	},
	&"silos": {"at": Vector2(-1.72, 1.62), "number": Vector2(-1.72, 0.60)},
	&"gantry": {"at": Vector2(-0.62, 1.32), "number": Vector2(-0.62, 0.60)},
	&"fuel": {"at": Vector2(0.44, 2.06), "number": Vector2(0.44, 1.53)},
	&"kiln": {"at": Vector2(0.44, 0.98), "number": Vector2(0.44, 0.60)},
	&"office": {"at": Vector2(1.74, 1.76), "number": Vector2(1.74, 0.88)},
	&"stack": {"at": Vector2(3.20, 1.96), "number": Vector2(2.72, 1.52)},
	&"works": {"at": Vector2(3.02, 0.54), "number": Vector2(2.54, 0.60)},
	# From the building site.
	&"huts": {"at": Vector2(-3.06, 1.56), "number": Vector2(-3.06, 0.74)},
	&"scaffolds": {"at": Vector2(-1.86, 1.90), "number": Vector2(-1.20, 1.90)},
	&"frame": {"at": Vector2(-1.86, 0.98), "number": Vector2(-1.36, 0.70)},
	&"donor": {"at": Vector2(-0.62, 1.10), "number": Vector2(-0.62, 0.76)},
	&"wing":
	{
		"at": Vector2(0.46, 0),
		"number": Vector2(1.14, 0.50),
		"firm": [Vector3(1.0, 0.8, 0.5), 0.42],
	},
	&"crane": {"at": Vector2(0.46, 1.60), "number": Vector2(0.46, 1.26)},
	&"highrise": {"at": Vector2(1.74, 1.72), "number": Vector2(1.74, 1.04)},
	&"leftovers":
	{
		"at": Vector2(3.04, 0),
		"number": Vector2(3.04, 1.98),
		"firm": [Vector3(1.1, 1.7, 0.3), 0.15],
	},
}
## The tractor is no thing for a wall: it stands beside, and its outline is on the ground.
const TRACTOR := &"tractor"
const TRACTOR_PLACE := Vector3(6.20, 0, -0.7)
const TRACTOR_TURN := -28.0
const TRACTOR_SIZE := Vector3(1.6, 1.7, 2.6)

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


## The plate with the number of an order, brass or not.
static func plate(order: Order, brass: bool) -> Node3D:
	var thing := Node3D.new()
	var piece := part(("b_%d" if brass else "n_%d") % order.number)
	var at: Vector2 = TROPHIES[order.id].number
	piece.position = Vector3(at.x, at.y, 0.006)
	thing.add_child(piece)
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
