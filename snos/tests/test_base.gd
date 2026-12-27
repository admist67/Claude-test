extends "res://tests/works_test.gd"
## The yard of the brigade: everything has room, stands untouched and breaks where it is hit; what
## the career has brought is shown, on the map and in the view behind the menu.
## godot --headless --fixed-fps 60 --path . -s res://tests/test_base.gd

const FILE := "user://test_base.cfg"
## What the graphics chip of a phone may be asked for by the things of the view, with everything
## earned: triangles without the grass and the trees, and the surfaces they come in.
const VIEW_TRIANGLES := 210000
const VIEW_SURFACES := 75
## Pages as large as on the phone, on a tablet and on a long phone with a cutout.
const PAGES: Array[Vector2i] = [Vector2i(1609, 720), Vector2i(1600, 1200), Vector2i(1760, 720)]


func _run() -> void:
	Career.file = FILE
	Career.forget()
	_test_lists()
	_test_walls()
	await _open("base", BaseLayout.WAYS, [])
	_test_starts()
	await _test_earned()
	await _throw(["block_pallet", "toilet", "tyres", "crate"])
	await _test_view()
	_test_pages()
	for page in PAGES:
		await _test_signs(page)
	await _close("base")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(FILE))


func _test_lists() -> void:
	var orders := Career.orders()
	var list := Trophies.list()
	_check(list.size() == orders.size(), "a trophy for every order")
	for i in mini(orders.size(), list.size()):
		_check(list[i].order == orders[i].id, "trophies in the order of the orders")
		_check((list[i].line as String).length() <= 80, "%s is told shortly" % list[i].title)
	for tool: StringName in ToolCards.ids():
		_check(BaseShelf.TOOLS.has(tool), "the rack has room for the %s" % tool)
	_check(Trophies.count() == 0 and Digger.count() == 0, "nothing is given for nothing")
	for i in orders.size():
		_finish(orders[i], false)
		_check(Trophies.count() == i + 1, "%s brings one thing" % orders[i].id)
		_check(orders[i].each or not Trophies.is_brass(orders[i].id), "no brass yet")
		_finish(orders[i], true)
		_check(Trophies.is_brass(orders[i].id), "brass for all premiums of %s" % orders[i].id)
		for part in Digger.parts():
			var brought: bool = part.order == orders[i].id
			_check(not brought or Digger.has(part.id), "%s brings %s" % [orders[i].id, part.id])
	_check(Digger.count() == Digger.PARTS.size(), "then the excavator is whole")
	Career.forget()


func _finish(order: Order, with_all: bool) -> void:
	var parts := order.targets.size() if order.each else order.bonuses.size() if with_all else 0
	Career._done[order.id] = range(parts)


## One can stand where one appears, and sees far enough.
func _test_starts() -> void:
	var man := CapsuleShape3D.new()
	man.radius = SHOULDERS
	man.height = TALL - STEP
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = man
	query.collision_mask = Structure.LAYER | Demolition.GROUND_LAYER
	var space := _scene.get_world_3d().direct_space_state
	for start: Transform3D in [_scene.map.start, BaseMap.trial_start()]:
		var at := start.origin + Vector3.UP * (STEP + (TALL - STEP) * 0.5)
		query.transform.origin = at
		_check(space.intersect_shape(query, 1).is_empty(), "%.1v is free to stand" % at)
		var ray := PhysicsRayQueryParameters3D.create(at, at - start.basis.z * 6.0)
		_check(space.intersect_ray(ray).is_empty(), "nothing in front of %.1v" % at)
		_check(_scene.map.borders.has_point(Vector2(at.x, at.z)), "%.1v is inside" % at)


func _test_earned() -> void:
	var earned := (_scene.map as BaseMap).earned
	var empty := _triangles(earned)
	_check(_firm_at(BaseEarned.digger().origin + Vector3.UP * 1.6), "the excavator is firm")
	for map in BaseShelf.WALLS:
		_check(_firm_at(BaseEarned.wall(map) * Vector3(1.0, 1.2, 0)), "so is the wall of %s" % map)
	_check(_firm_at(BaseEarned.rack() * Vector3(1.0, 1.8, 0)), "and the rack")
	for id in BaseNook.PLACES:
		if BaseNook.is_big(id):
			var box := BaseNook.firm_box(id)
			_check_room(id, box[0], BaseEarned.nook() * (box[1] as Transform3D))
	_earn_all()
	await earned.refresh()
	await physics_frame
	var full := _triangles(earned)
	print("base: %d triangles at the beginning, %d with everything" % [empty, full])
	_check(full > empty * 1.3, "what has been earned is there")
	for id in BaseNook.PLACES:
		var at: Transform3D = BaseEarned.nook() * (BaseNook.firm_box(id)[1] as Transform3D)
		_check(not BaseNook.is_big(id) or _firm_at(at.origin), "the %s is firm" % id)
	for order in Career.orders():
		var spec := BaseShelf.TROPHIES[order.id]
		if spec.has("firm"):
			var at := Vector3(spec.at.x, spec.firm[0].y * 0.5, spec.firm[1])
			_check_room(
				order.id,
				spec.firm[0],
				BaseEarned.wall(order.map).translated_local(at),
				Structure.LAYER
			)
	for way: Array in BaseLayout.WAYS:
		for i in way.size() - 1:
			_check_way(way[i], way[i + 1])
	Career.forget()
	# Two at once: the later one counts, and nothing of the first is left behind.
	earned.refresh()
	await earned.refresh()
	await process_frame
	_check(_triangles(earned) == empty, "and gone with the career")


func _earn_all() -> void:
	for order in Career.orders():
		_finish(order, true)
	Career._owned.assign(ToolCards.ids())
	for find: Dictionary in Finds.LIST:
		Finds.take(find.id)


## A big thing sticks in no other: its box, a little above the ground, touches nothing firm.
func _check_room(
	title: StringName,
	size: Vector3,
	at: Transform3D,
	mask := Structure.LAYER | Demolition.GROUND_LAYER
) -> void:
	var box := BoxShape3D.new()
	box.size = size - Vector3.ONE * 0.1
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = box
	query.collision_mask = mask
	query.transform = at
	var hits := _scene.get_world_3d().direct_space_state.intersect_shape(query, 4)
	for hit in hits:
		var ride := _site.ride(hit)
		var other: String = ride.structure.blueprint.name if ride else "something firm"
		_check(false, "the %s has room, but there is %s" % [title, other])


## Nothing that was brought home stands in the way of who walks there.
func _check_way(from: Vector2, to: Vector2) -> void:
	var man := CapsuleShape3D.new()
	man.radius = SHOULDERS
	man.height = TALL - STEP
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = man
	query.collision_mask = Demolition.GROUND_LAYER
	var hit := _walk(from, to, query)
	_check(hit.is_empty(), "the way is free at %.1v" % hit.get("position", from))


## Every trophy is on the wall of its place, with its number, and none touches another.
func _test_walls() -> void:
	for place in District.all():
		var spec := BaseShelf.WALLS[place.map]
		var taken: Dictionary[String, Rect2] = {}
		for order in place.orders:
			_check(BaseShelf.TROPHIES.has(order.id), "a wall has room for %s" % order.id)
			if order.id != BaseShelf.TRACTOR:
				_take(taken, String(order.id), BaseShelf.trophy(order.id))
			_take(taken, "the number %d" % order.number, BaseShelf.plate(order, true))
		var board: Rect2 = spec.board
		for title in taken:
			var box := taken[title]
			var fits := box.position.x > board.position.x and box.end.x < board.end.x
			_check(fits, "%s is before its wall" % title)


func _take(taken: Dictionary[String, Rect2], title: String, thing: Node3D) -> void:
	var size := BaseShelf.box_of(thing)
	thing.free()
	var box := Rect2(size.position.x, size.position.y, size.size.x, size.size.y)
	for other in taken:
		_check(not box.grow(0.01).intersects(taken[other]), "%s is clear of %s" % [title, other])
	taken[title] = box


func _firm_at(spot: Vector3) -> bool:
	var ball := SphereShape3D.new()
	ball.radius = 0.4
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = ball
	query.collision_mask = Demolition.GROUND_LAYER
	query.transform.origin = spot
	return not _scene.get_world_3d().direct_space_state.intersect_shape(query, 1).is_empty()


func _triangles(root_node: Node) -> int:
	var sum := 0
	for piece: MeshInstance3D in root_node.find_children("*", "MeshInstance3D", true, false):
		if piece.is_visible_in_tree():
			for i in piece.mesh.get_surface_count():
				sum += (piece.mesh as ArrayMesh).surface_get_array_index_len(i) / 3
	return sum


func _test_view() -> void:
	var scene: PackedScene = load("res://ui/base/base_view.tscn")
	# Somebody may leave the page while the yard is still being built.
	for frames: int in [1, 20, 60]:
		var left: BaseView = scene.instantiate()
		root.add_child(left)
		for i in frames:
			await process_frame
		left.queue_free()
		await process_frame
	var view: BaseView = scene.instantiate()
	root.add_child(view)
	await view.ready_to_show
	var screen := Vector2(view.get_viewport().get_visible_rect().size)
	for what in BaseLayout.SPOTS:
		var at := view.camera().unproject_position(view.spot(what)) / screen
		var inside := Rect2(0.04, 0.1, 0.92, 0.7).has_point(at)
		_check(inside, "one sees %s from the first view: %.2v" % [what, at])
	for what in BaseLayout.VIEWS:
		view.look_to(what)
		await _wait(1.3)
		var target: Vector3 = BaseLayout.VIEWS[what][1]
		var middle := view.camera().unproject_position(target) / screen
		_check(middle.distance_to(Vector2.ONE * 0.5) < 0.05, "the camera has come to %s" % what)
	view.look_to(&"")
	_earn_all()
	await view.refresh()
	await process_frame
	var surfaces := 0
	for still: Node3D in view.find_children("*", "Still", true, false):
		surfaces += still.get_child_count()
	var sum := _triangles(view._map)
	print("base: the view has %d triangles in %d surfaces" % [sum, surfaces])
	_check(sum <= VIEW_TRIANGLES, "a phone can draw the view: %d triangles" % sum)
	_check(surfaces <= VIEW_SURFACES, "in %d surfaces" % surfaces)
	Career.forget()
	view.queue_free()
	await process_frame


## The lists beside the things: nothing at the beginning, everything at the end.
func _test_pages() -> void:
	for all: bool in [false, true]:
		if all:
			_earn_all()
		var walls := YardScreen.trophies()
		var places := District.all()
		_check(
			walls.what == places[-1 if all else 0].map, "the last wall with trophies comes first"
		)
		for i in places.size():
			walls._tabs[i].pressed.emit()
			_check(walls.what == places[i].map, "the tab of %s shows its wall" % places[i].title)
			_check(BaseLayout.VIEWS.has(walls.what), "and the camera knows the way")
			_check(walls._list.get_child_count() == places[i].orders.size(), "all of its trophies")
		var found := YardScreen.finds()
		_check(found._list.get_child_count() == Finds.LIST.size(), "all finds are told about")
		for page: YardScreen in [walls, found]:
			page.free()
	_check(Settings.value("seen_finds") == Finds.count(), "the finds have been seen")
	Career.forget()


## On a page of this size every sign is on the screen, clear of the others and of the buttons.
func _test_signs(page: Vector2i) -> void:
	var window := SubViewport.new()
	window.size = page
	root.add_child(window)
	var camera := Camera3D.new()
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.fov = BaseLayout.WIDE
	window.add_child(camera)
	var view: Array = BaseLayout.VIEWS[&""]
	camera.look_at_from_position(view[0], view[1])
	var base := BaseScreen.new()
	base.theme = load("res://ui/theme/theme.tres")
	base.camera = camera
	base.spots = BaseLayout.SPOTS
	window.add_child(base)
	base.refresh()
	await _wait(0.1)
	var taken: Dictionary[String, Rect2] = {}
	for one: Button in base.find_children("*", "Button", true, false):
		var box := one.get_global_rect()
		_check(Rect2(Vector2.ZERO, page).encloses(box), "%s is on the page %s" % [one.name, page])
		for other in taken:
			_check(not box.intersects(taken[other]), "%s is clear of %s" % [one.name, other])
		taken[one.name] = box
	_check(taken.size() == BaseScreen.SIGNS.size() + 3, "all signs and the buttons are there")
	window.queue_free()
	await process_frame
