extends "res://tests/works_test.gd"
## The yard of the brigade: everything has room, stands untouched and breaks where it is hit; what
## the career has brought is shown, on the map and in the view behind the menu.
## godot --headless --fixed-fps 60 --path . -s res://tests/test_base.gd

const FILE := "user://test_base.cfg"


func _run() -> void:
	Career.file = FILE
	Career.forget()
	_test_lists()
	await _open("base", BaseLayout.WAYS, [])
	_test_starts()
	await _test_earned()
	await _throw(["block_pallet", "toilet", "tyres", "crate"])
	await _test_view()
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
	_check(Digger.count() == 1 and Digger.has(&"engine"), "the tower brings the engine")
	_check(not Digger.has(&"boom"), "the rest is still to come")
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
	_check(_firm_at(BaseEarned.wall() * Vector3(1.0, 1.2, 0)), "so is the trophy wall")
	_check(_firm_at(BaseEarned.rack() * Vector3(1.0, 1.8, 0)), "and the rack")
	for order in Career.orders():
		_finish(order, true)
	Career._owned.assign(ToolCards.ids())
	await earned.refresh()
	var full := _triangles(earned)
	print("base: %d triangles at the beginning, %d with everything" % [empty, full])
	_check(full > empty * 1.3, "what has been earned is there")
	Career.forget()
	# Two at once: the later one counts, and nothing of the first is left behind.
	earned.refresh()
	await earned.refresh()
	await process_frame
	_check(_triangles(earned) == empty, "and gone with the career")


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
	for what in BaseLayout.SPOTS:
		view.look_to(what)
		await _wait(1.3)
		var target: Vector3 = BaseLayout.VIEWS[what][1]
		var middle := view.camera().unproject_position(target) / screen
		_check(middle.distance_to(Vector2.ONE * 0.5) < 0.05, "the camera has come to %s" % what)
	view.look_to(&"")
	await view.refresh()
	view.queue_free()
	await process_frame
