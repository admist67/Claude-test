class_name BaseEarned
extends Node3D
## What the yard shows of the career: bought tools on the rack and chalk where the others will
## hang, trophies on their walls, what has been found round the tea table, the excavator as far as
## it has been mended. It does not break.

const CHALK := preload("res://maps/base/chalk.scn")
const FAR_DIGGER := preload("res://maps/base/digger_far.glb")
## What of the excavator one runs into.
const FIRM: Array[String] = ["base", "house", "boom", "stick", "bucket"]
## Milliseconds after which a frame has done enough.
const AT_ONCE := 3

static var _lines: Node

## Seen from afar only, behind the menu.
var is_view := false

## One for the yard, one for each wall and one for the tea table: each has only its own light.
var _stills: Array[Still] = []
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
	return [Career.tools(), Trophies.count(), Digger.count(), Finds.count()]


## Where the board of the rack is, with its front to +Z and the ground at zero.
static func rack() -> Transform3D:
	var shop := BaseMap.place_of(BaseLayout.YARD_THINGS[0])
	return shop * Transform3D(Basis.IDENTITY, BaseLayout.RACK_IN_WORKSHOP)


## The wall for what comes from this map.
static func wall(map: StringName) -> Transform3D:
	return _at(BaseLayout.WALLS[map])


static func nook() -> Transform3D:
	return _at(BaseLayout.NOOK)


static func digger() -> Transform3D:
	return _at(BaseLayout.DIGGER)


## Where the one on hire stands.
static func hired() -> Transform3D:
	return _at(BaseLayout.HIRED)


static func _at(spot: Array) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, deg_to_rad(spot[2])), Vector3(spot[0], 0, spot[1]))


## The layer of a wall, or with the number after the last one that of the tea table.
static func layer_of(place: int) -> int:
	return YardLights.OWN << place


## Looks everything up in the career. Takes a few frames, until then the old state stays.
func refresh() -> void:
	_turn += 1
	_shown = _state()
	var turn := _turn
	var machine := DiggerModel.new(FAR_DIGGER) if is_view else DiggerModel.new()
	machine.show_state(Digger.mended())
	machine.visible = false
	add_child(machine)
	var fresh: Array[Still] = []
	var since := Time.get_ticks_msec()
	for step in _steps(fresh, machine):
		step.call()
		if Time.get_ticks_msec() - since < AT_ONCE:
			continue
		await get_tree().process_frame
		since = Time.get_ticks_msec()
		if turn != _turn:  # something else has been earned meanwhile
			_drop(fresh, machine)
			return
	for still in fresh:
		await still.finish()
		if turn != _turn:
			_drop(fresh, machine)
			return
	_drop(_stills, null)
	_stills = fresh
	for still in _stills:
		still.visible = true
	if not is_view:
		_make_firm(machine)
	machine.free()


func _drop(stills: Array[Still], machine: DiggerModel) -> void:
	for still in stills:
		still.queue_free()
	if machine:
		machine.free()


## All that has to be done, bit by bit; what is made goes to `fresh`.
func _steps(fresh: Array[Still], machine: DiggerModel) -> Array[Callable]:
	var yard := _begin(fresh, YardLights.FIRM)
	var steps: Array[Callable] = [
		func() -> void: yard.add_node(_alone("rack"), rack()),
	]
	if _shows_machine():
		steps.append(func() -> void: yard.add_node(machine, digger()))
	for id in BaseShelf.TOOLS:
		steps.append(_add_tool.bind(yard, id))
	var places := District.all()
	for i in places.size():
		var still := _begin(fresh, layer_of(i))
		steps.append(_add_wall.bind(still, places[i]))
		for order in places[i].orders if places[i].is_open() else []:
			steps.append(_add_trophy.bind(still, order))
	var corner := _begin(fresh, layer_of(places.size()))
	steps.append(func() -> void: corner.add_node(_alone("nook"), nook()))
	for id in BaseNook.PLACES:
		steps.append(_add_find.bind(corner, id))
	return steps


## A whole one stands in the yard to be driven, see DiggerPark; behind the menu it is always shown.
func _shows_machine() -> bool:
	return is_view or not Digger.is_whole()


## In the tree, though unseen: whatever happens meanwhile, it goes with this node.
func _begin(fresh: Array[Still], layer: int) -> Still:
	var made := Still.new()
	made.layers = layer
	if is_view:
		made.alike = BaseLayout.ALIKE
	made.visible = false
	add_child(made)
	fresh.append(made)
	return made


## Before a place is open there is only the frame of its wall. The sun is behind the walls and low:
## whatever is before one has no other shadow than that of the wall.
func _add_wall(to: Still, place: District) -> void:
	var at := wall(place.map)
	var spec := BaseShelf.WALLS[place.map]
	to.add_node(_alone(spec.frame), at)
	if not place.is_open():
		return
	if spec.has("boards"):
		to.add_node(_alone(spec.boards), at)
	for x: float in spec.lamps:
		var foot := Vector3(x, spec.lamp_at.x, spec.lamp_at.y)
		to.add_node(_alone("lamp"), at * Transform3D(Basis.IDENTITY, foot), false)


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
		to.add_node(_once(BaseShelf.tool(id)), rack(), false)
	else:
		_add_chalk(to, id, rack())


func _add_trophy(to: Still, order: Order) -> void:
	var at := wall(order.map)
	if not Trophies.has(order.id):
		_add_chalk(to, order.id, at)
	elif order.id == BaseShelf.TRACTOR:
		to.add_building(Blueprint.skin("tractor"), {}, at * BaseShelf.tractor_place())
	else:
		to.add_node(_once(BaseShelf.trophy(order.id)), at, false)
	to.add_node(_once(BaseShelf.plate(order, Trophies.is_brass(order.id))), at, false)


func _add_find(to: Still, id: StringName) -> void:
	var throws := BaseNook.is_big(id) and Finds.has(id)
	to.add_node(_once(BaseNook.thing(id, is_view)), nook(), throws and not is_view)
	if throws and is_view:
		var box := BaseNook.firm_box(id)
		to.add_shade(box[0], nook() * (box[1] as Transform3D))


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
	for title in FIRM if _shows_machine() else []:
		var piece: MeshInstance3D = machine.find_child(title, true, false)
		var shape := piece.mesh.create_convex_shape(true, true)
		_block(shape, digger() * Still.place_in(machine, piece))
	_box(Vector3(5.7, 1.5, 0.08), rack(), Vector3(0, 1.73, 0))
	for map in BaseShelf.WALLS:
		var size := Vector3(BaseShelf.WALLS[map].wide, BaseShelf.HIGH, 0.18)
		_box(size, wall(map), Vector3(0, size.y * 0.5, -0.06))
	for order in Career.orders():
		var spec := BaseShelf.TROPHIES[order.id]
		if spec.has("firm") and Trophies.has(order.id):
			var size: Vector3 = spec.firm[0]
			_box(size, wall(order.map), Vector3(spec.at.x, size.y * 0.5, spec.firm[1]))
	if Trophies.has(BaseShelf.TRACTOR):
		var place := wall(&"village") * BaseShelf.tractor_place()
		_box(BaseShelf.TRACTOR_SIZE, place, Vector3.UP * 0.85)
	for part: Array in BaseNook.FIRM:
		_box(part[0], nook(), part[1])
	for id in BaseNook.PLACES:
		if BaseNook.is_big(id) and Finds.has(id):
			var part := BaseNook.firm_box(id)
			_box(part[0], nook() * (part[1] as Transform3D))


func _box(size: Vector3, at: Transform3D, middle := Vector3.ZERO) -> void:
	var box := BoxShape3D.new()
	box.size = size
	_block(box, at * Transform3D(Basis.IDENTITY, middle))


func _block(shape: Shape3D, at: Transform3D) -> void:
	var node := CollisionShape3D.new()
	node.shape = shape
	node.transform = at
	_body.add_child(node)
