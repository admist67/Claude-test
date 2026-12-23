extends SceneTree
## godot --headless --path . -s res://tests/test_support_graph.gd   (exit 0 = green)

var _failed := 0


func _initialize() -> void:
	_test_tower_loads()
	_test_cut_tower_falls_as_one()
	_test_two_posts_share_a_beam()
	print("support graph: %s" % ("ok" if _failed == 0 else "%d FAILED" % _failed))
	quit(1 if _failed else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
		printerr("[Failed] " + what)


func _tower(height: int) -> SupportGraph:
	var graph := SupportGraph.new()
	for i in height:
		graph.add_element(10.0, i == 0)
		if i > 0:
			graph.add_bond(i - 1, i, 100.0)
	graph.build()
	return graph


func _test_tower_loads() -> void:
	var graph := _tower(5)
	graph.solve()
	_check(graph.islands.is_empty(), "a standing tower has no islands")
	_check(is_equal_approx(graph.bond_load[0], 40.0), "the lowest bond carries all above it")
	_check(is_equal_approx(graph.bond_load[3], 10.0), "the top bond carries one block")


func _test_cut_tower_falls_as_one() -> void:
	var graph := _tower(6)
	graph.alive[2] = 0
	graph.solve()
	_check(graph.islands.size() == 1, "one island above the cut")
	_check(graph.islands[0].size() == 3, "the island keeps all three blocks")
	_check(is_equal_approx(graph.bond_load[0], 10.0), "the stump carries only itself")


func _test_two_posts_share_a_beam() -> void:
	var graph := SupportGraph.new()
	graph.add_element(5.0, true)
	graph.add_element(5.0, true)
	graph.add_element(30.0, false)
	var strong := graph.add_bond(0, 2, 200.0)
	var weak := graph.add_bond(1, 2, 100.0)
	graph.build()
	graph.solve()
	_check(is_equal_approx(graph.bond_load[strong], 20.0), "the strong post takes two thirds")
	_check(is_equal_approx(graph.bond_load[weak], 10.0), "the weak post takes one third")
	graph.bond_alive[strong] = 0
	graph.solve()
	_check(is_equal_approx(graph.bond_load[weak], 30.0), "the last post takes everything")
