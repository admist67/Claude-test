class_name BaseEarned
extends Node3D
## What the yard shows of the career: bought tools on the rack and chalk where the others will
## hang, trophies on their wall, the excavator as far as it has been mended. It does not break.

const CHALK := preload("res://maps/base/chalk.scn")
const FAR_DIGGER := preload("res://maps/base/digger_far.glb")
## What of the excavator, the wall and the trophies one runs into.
const FIRM: Array[String] = ["base", "house", "boom", "stick", "bucket"]

static var _lines: Node

## Seen from afar only, behind the menu.
var is_view := false

var _still: Still
var _body: StaticBody3D
var _turn := 0
## What of the career it shows now.
var _shown := []


func _ready() -> void:
	Career.news.changed.connect(_on_news)


func _exit_tree() -> void:
	BaseShelf.put_away()
	if _lines:
		_lines.free()
		_lines = null


## What is bought while the yard is there comes to its place, too.
func _on_news() -> void:
	if _turn > 0 and _shown != _state():
		refresh()


static func _state() -> Array:
	return [Career.tools(), Trophies.count(), Digger.count()]


## Where the board of the rack is, with its front to +Z and the ground at zero.
static func rack() -> Transform3D:
	var shop := BaseMap.place_of(BaseLayout.YARD_THINGS[0])
	return shop * Transform3D(Basis.IDENTITY, BaseLayout.RACK_IN_WORKSHOP)


static func wall() -> Transform3D:
	return _at(BaseLayout.WALL)


static func digger() -> Transform3D:
	return _at(BaseLayout.DIGGER)


static func _at(spot: Array) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(spot[2])), Vector3(spot[0], 0, spot[1]))


## Looks everything up in the career. Takes a few frames, until then the old state stays.
func refresh() -> void:
	_turn += 1
	_shown = _state()
	var turn := _turn
	var fresh := Still.new()
	if is_view:
		fresh.alike = BaseLayout.ALIKE
	var machine := DiggerModel.new(FAR_DIGGER) if is_view else DiggerModel.new()
	machine.show_state(Digger.mended())
	# In the tree, though unseen: whatever happens meanwhile, they go with this node.
	for node: Node3D in [fresh, machine]:
		node.visible = false
		add_child(node)
	var steps: Array[Callable] = [
		func() -> void: _add_boards(fresh),
		func() -> void: fresh.add_node(machine, digger()),
	]
	for id in BaseShelf.TOOLS:
		steps.append(_add_tool.bind(fresh, id))
	for trophy in Trophies.list():
		steps.append(_add_trophy.bind(fresh, trophy.order))
	for step in steps:
		step.call()
		await get_tree().process_frame
		if turn != _turn:  # something else has been earned meanwhile
			fresh.free()
			machine.free()
			return
	fresh.layers = YardLights.FIRM
	await fresh.finish()
	if turn != _turn:
		fresh.queue_free()
		machine.free()
		return
	fresh.visible = true
	if _still:
		_still.queue_free()
	_still = fresh
	if not is_view:
		_make_firm(machine)
	machine.free()


func _add_boards(to: Still) -> void:
	to.add_node(_alone("rack"), rack())
	to.add_node(_alone("wall"), wall())
	for x: float in [-3.2, 0.0, 3.2]:
		to.add_node(_alone("lamp"), wall() * Transform3D(Basis.IDENTITY, Vector3(x, 3.06, -0.12)))


## A node to be added by itself, so that Still looks into it.
static func _alone(title: String) -> Node3D:
	var holder := Node3D.new()
	holder.add_child(BaseShelf.part(title))
	return _once(holder)


## Freed after this frame: Still takes copies.
static func _once(node: Node3D) -> Node3D:
	node.queue_free()
	return node


func _add_tool(to: Still, id: StringName) -> void:
	if Career.owns(id):
		to.add_node(_once(BaseShelf.tool(id)), rack())
	else:
		_add_chalk(to, id, rack())


func _add_trophy(to: Still, order: StringName) -> void:
	if Trophies.has(order) and order == BaseShelf.TRACTOR:
		var place := wall() * BaseShelf.tractor_place()
		to.add_building(Blueprint.skin("tractor"), {}, place)
	elif Trophies.has(order):
		to.add_node(_once(BaseShelf.trophy(order)), wall())
	else:
		_add_chalk(to, order, wall())
	var index := Career.find(order).number
	var plate := BaseShelf.part("n_%d" % index)
	if Trophies.is_brass(order):
		for i in plate.mesh.get_surface_count():
			plate.set_surface_override_material(i, SurfaceLibrary.solid("sign_brass"))
	var at: Vector2 = BaseShelf.TROPHIES[order].number
	plate.position = Vector3(at.x, at.y, 0.006)
	var holder := Node3D.new()
	holder.add_child(plate)
	to.add_node(_once(holder), wall())


func _add_chalk(to: Still, title: StringName, at: Transform3D) -> void:
	var line: Mesh = (_chalk().get_node(NodePath(title)) as MeshInstance3D).mesh
	to.add_flat(line, SurfaceLibrary.solid("chalk"), at)


static func _chalk() -> Node:
	if _lines == null:
		_lines = CHALK.instantiate()
	return _lines


func _make_firm(machine: DiggerModel) -> void:
	if _body:
		_body.queue_free()
	_body = StaticBody3D.new()
	_body.collision_layer = Demolition.GROUND_LAYER
	_body.collision_mask = 0
	add_child(_body)
	for title in FIRM:
		var piece: MeshInstance3D = machine.find_child(title, true, false)
		var shape := piece.mesh.create_convex_shape(true, true)
		_block(shape, digger() * Still.place_in(machine, piece))
	_box(Vector3(5.7, 1.5, 0.08), rack() * Transform3D(Basis.IDENTITY, Vector3(0, 1.73, 0)))
	_box(Vector3(9.8, 2.8, 0.18), wall() * Transform3D(Basis.IDENTITY, Vector3(0, 1.4, -0.06)))
	if Trophies.has(BaseShelf.TRACTOR):
		var middle := Transform3D(Basis.IDENTITY, Vector3.UP * 0.85)
		_box(BaseShelf.TRACTOR_SIZE, wall() * BaseShelf.tractor_place() * middle)
	if Trophies.has(&"chain"):
		var at: Vector2 = BaseShelf.TROPHIES[&"chain"].at
		_box(
			Vector3(1.7, 0.64, 0.74),
			wall() * Transform3D(Basis.IDENTITY, Vector3(at.x, 0.32, 0.62))
		)


func _box(size: Vector3, at: Transform3D) -> void:
	var box := BoxShape3D.new()
	box.size = size
	_block(box, at)


func _block(shape: Shape3D, at: Transform3D) -> void:
	var node := CollisionShape3D.new()
	node.shape = shape
	node.transform = at
	_body.add_child(node)
