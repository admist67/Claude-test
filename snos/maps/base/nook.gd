class_name BaseNook
extends RefCounted
## Where the brigade drinks its tea in the evening, among the things it has found. How it is built
## is in art/base_nook.py; what stands where is here. The front looks to +Z, the floor is at zero.

## `at` is the foot of a thing and `turn` its degrees, `size` about how much room it takes. The big
## ones stand around, one runs into them.
const PLACES: Dictionary[StringName, Dictionary] = {
	&"samovar": {"at": Vector3(0.0, 0.81, 0.10), "turn": 0.0, "size": Vector3(0.34, 0.45, 0.34)},
	&"radio": {"at": Vector3(-1.22, 1.36, -1.10), "turn": 6.0, "size": Vector3(0.75, 0.35, 0.30)},
	&"cat": {"at": Vector3(-0.44, 1.36, -1.08), "turn": -14.0, "size": Vector3(0.20, 0.35, 0.22)},
	&"typewriter":
	{"at": Vector3(0.24, 1.36, -1.08), "turn": 8.0, "size": Vector3(0.40, 0.2, 0.32)},
	&"capsule": {"at": Vector3(1.12, 1.36, -1.10), "turn": 0.0, "size": Vector3(0.60, 0.2, 0.2)},
	&"guitar": {"at": Vector3(1.74, 0.07, -0.95), "turn": -24.0, "size": Vector3(0.36, 1.0, 0.12)},
	&"motorbike": {"at": Vector3(3.45, 0, -0.5), "turn": 26.0, "size": Vector3(1.6, 1.1, 2.2)},
	&"trolley": {"at": Vector3(-2.8, 0, 0.5), "turn": -14.0, "size": Vector3(0.9, 1.2, 1.6)},
	&"boat": {"at": Vector3(0.25, 0, 3.15), "turn": 82.0, "size": Vector3(1.3, 0.5, 3.4)},
}
## Boxes one runs into, as [size, middle]: the back, the side, the table, the bench, the roof and
## its posts.
const FIRM := [
	[Vector3(4.2, 2.0, 0.1), Vector3(0, 1.1, -1.28)],
	[Vector3(0.1, 1.1, 1.7), Vector3(2.08, 0.65, -0.4)],
	[Vector3(1.5, 0.8, 0.8), Vector3(0, 0.4, 0.08)],
	[Vector3(3.1, 0.52, 0.36), Vector3(-0.1, 0.26, -0.8)],
	[Vector3(4.6, 0.12, 3.0), Vector3(0, 2.6, 0)],
	[Vector3(0.12, 2.6, 0.12), Vector3(-2.03, 1.3, 1.23)],
	[Vector3(0.12, 2.6, 0.12), Vector3(2.03, 1.3, 1.23)],
]
const LAMP := Vector3(0.0, 1.86, 0.10)
## Lean copies for the view behind the menu, made by art/base_thin.py.
const FAR := "res://maps/base/finds_far.glb"
## A card stands on the table and the shelf, a peg on the ground.
const CARD := "ask"
const PEG := "ask_big"


## A thing in its place, or the tag that says it is still missing.
static func thing(id: StringName, is_far := false) -> Node3D:
	var holder := Node3D.new()
	var piece: Node3D = null
	if Finds.has(id):
		piece = _model(id, is_far)
	else:
		piece = BaseShelf.part(PEG if is_big(id) else CARD)
		piece.rotation.y = -deg_to_rad(PLACES[id].turn)  # it looks to the front all the same
	piece.transform = _spot(id) * piece.transform
	holder.add_child(piece)
	return holder


static func _spot(id: StringName) -> Transform3D:
	var spec := PLACES[id]
	return Transform3D(Basis(Vector3.UP, deg_to_rad(spec.turn)), spec.at)


## The box of a big one that is there, as [size, place].
static func firm_box(id: StringName) -> Array:
	var size: Vector3 = PLACES[id].size
	return [size, _spot(id) * Transform3D(Basis.IDENTITY, Vector3.UP * size.y * 0.5)]


static func is_big(id: StringName) -> bool:
	return PLACES[id].at.y == 0.0


## A crate of its size where nobody has made a model yet.
static func _model(id: StringName, is_far: bool) -> Node3D:
	if not (Finds as GDScript).has_method(&"model"):
		return _crate(PLACES[id].size)
	return _far(id) if is_far else (Finds as GDScript).call(&"model", id) as Node3D


static func _far(id: StringName) -> Node3D:
	var all: Node3D = (load(FAR) as PackedScene).instantiate()
	for part in all.get_children():
		if part.name != id:
			part.free()
	SurfaceLibrary.dress(all)
	return all


static func _crate(size: Vector3) -> Node3D:
	var box := BoxMesh.new()
	box.size = size
	var piece := MeshInstance3D.new()
	piece.mesh = box
	piece.material_override = SurfaceLibrary.solid("wood_old")
	piece.position.y = size.y * 0.5
	var foot := Node3D.new()
	foot.add_child(piece)
	return foot
