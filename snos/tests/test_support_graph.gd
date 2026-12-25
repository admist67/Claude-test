extends SceneTree
## godot --headless --path . -s res://tests/test_support_graph.gd   (exit 0 = green)

const BUILDINGS: Array[String] = [
	"test_brick_wall", "test_log_wall", "test_concrete", "test_glass", "test_metal", "test_house"
]

var _failed := 0


func _initialize() -> void:
	_test_tower()
	_test_cut_tower_falls_as_one()
	_test_two_posts_share_a_beam()
	_test_weight_finds_a_better_way()
	_test_far_joint_does_not_feel_the_hole()
	for building in BUILDINGS:
		_test_building_stands(building)
	_test_house_without_a_wall()
	_test_what_shakes_a_house_loose()
	print("support graph: %s" % ("ok" if _failed == 0 else "%d FAILED" % _failed))
	quit(1 if _failed else 0)


func _check(ok: bool, what: String) -> void:
	if not ok:
		_failed += 1
		printerr("[Failed] " + what)


func _graph(masses: Array, anchored: Array, bonds: Array) -> SupportGraph:
	var graph := SupportGraph.new()
	graph.mass = PackedFloat32Array(masses)
	graph.anchored = PackedInt32Array(anchored)
	graph.center.resize(masses.size())
	graph.bond_middle.resize(bonds.size())
	graph.bond_width.resize(bonds.size())
	graph.bond_width.fill(1.0)
	var capacity := PackedFloat32Array()
	var easy := PackedInt32Array()
	var hard := PackedInt32Array()
	for bond: Array in bonds:  # upper, lower, capacity
		graph.bond_a.append(bond[0])
		graph.bond_b.append(bond[1])
		capacity.append(bond[2])
		easy.append(1)
		hard.append(6)
	graph.setup(capacity, capacity, easy, hard)
	return graph


func _tower() -> SupportGraph:
	return _graph(
		[10, 10, 10, 10, 10, 10],
		[1, 0, 0, 0, 0, 0],
		[[1, 0, 45], [2, 1, 45], [3, 2, 45], [4, 3, 45], [5, 4, 45]]
	)


func _test_tower() -> void:
	var graph := _tower()
	graph.solve()
	_check(graph.islands.is_empty(), "a standing tower has no islands")
	_check(
		graph.overloaded.size() == 1 and graph.overloaded.has(0),
		"only the lowest bond is overloaded"
	)
	graph.solve(0.5)
	_check(graph.overloaded.is_empty(), "half the weight overloads nothing")


func _test_cut_tower_falls_as_one() -> void:
	var graph := _tower()
	graph.bond_health[2] = 0.0
	graph.solve()
	_check(graph.islands.size() == 1, "one island above the cut")
	_check(graph.islands[0].size() == 3, "the island keeps all three blocks")
	_check(graph.overloaded.is_empty(), "the stump carries only itself")


func _test_two_posts_share_a_beam() -> void:
	var graph := _graph([5, 5, 30], [1, 1, 0], [[2, 0, 24], [2, 1, 12]])
	graph.solve()
	_check(graph.overloaded.is_empty(), "two posts hold the beam")
	graph.bond_health[0] = 0.0
	for i in 6:
		graph.solve(1.0, i == 0)
	_check(graph.overloaded.size() == 1, "the weak post alone is overloaded")
	_check(absf(graph.overloaded.get(1, 0.0) - 2.5) < 0.2, "it carries the whole beam")


## A heavy block stands on a weak pillar and touches the top of a strong one: the weight finds that
## out by itself, and without the strong one the weak one gives way.
func _test_weight_finds_a_better_way() -> void:
	var masses := [5, 5, 30, 5, 5, 5, 5]
	var bonds := [[1, 0, 20], [2, 1, 60], [4, 3, 90], [5, 4, 90], [6, 5, 90], [2, 6, 90]]
	var graph := _graph(masses, [1, 0, 0, 1, 0, 0, 0], bonds)
	graph.solve()
	_check(graph.overloaded.has(0), "at first the weak pillar carries it all")
	for i in 12:
		graph.solve(1.0, false)
	_check(graph.overloaded.is_empty(), "then the strong one helps it")
	graph.restore()
	graph.bond_health[5] = 0.0
	for i in 12:
		graph.solve(1.0, i == 0)
	_check(graph.overloaded.has(0), "without a neighbour nothing helps")


func _test_far_joint_does_not_feel_the_hole() -> void:
	var graph := _tower()
	var joint := graph.bond_middle[0]
	graph.wounds = PackedVector3Array([joint])
	graph.solve()
	_check(graph.overloaded.has(0) and graph.away.has(0), "at the hole a joint gives way")
	graph.wounds = PackedVector3Array([joint + Vector3.RIGHT * 9.0])
	graph.solve()
	_check(graph.overloaded.is_empty(), "nine metres from the hole the same joint holds")
	graph.wounds = PackedVector3Array([joint + Vector3.RIGHT * 0.7])
	graph.solve()
	_check(graph.overloaded.has(0), "beside a small hole it does feel it")
	graph.wounds = PackedVector3Array([joint + Vector3.RIGHT * 4.0])
	graph.solve(20.0)
	_check(graph.overloaded.is_empty(), "a small hole is not felt four metres away")
	graph.wounds.append(joint + Vector3.RIGHT * 9.0)
	graph.solve(20.0)
	_check(graph.overloaded.is_empty(), "two small holes are not a big one")
	for metres: float in [7.5, 5.5]:
		graph.wounds.append(joint + Vector3.RIGHT * metres)
	graph.solve(20.0)
	_check(graph.overloaded.has(0), "a big one is felt")
	graph.wounds = PackedVector3Array([joint])
	graph.blows = PackedVector3Array([joint + Vector3.RIGHT * 9.0])
	graph.solve(3.0, false)
	_check(graph.overloaded.is_empty(), "nine metres from the blow a collapse has died away")
	graph.room = 9.0
	graph.solve(3.0, false)
	_check(graph.overloaded.has(0), "in a building shaken loose it goes on")
	graph.tired = 3.0
	graph.solve(3.0, false)
	_check(graph.overloaded.is_empty(), "long after the last blow it stops")


func _test_what_shakes_a_house_loose() -> void:
	var house := _structure("test_house")
	house.shake(48000.0, 0.0)
	house.shake(48000.0, 3.0)
	_check(house.shaken == 0.0, "rockets one after another leave the house sound")
	house.shake(42000.0, 3.2)
	_check(house.shaken > 0.0, "blasts at once shake it loose")
	house.restore()
	house.shake(95000.0, 9.0)
	_check(is_equal_approx(house.shaken, 95000.0 - Structure.BRIDGED), "a bomb shakes it alone")


func _structure(building: String) -> Structure:
	return Structure.new(Blueprint.read(building), Transform3D.IDENTITY, RID())


func _test_building_stands(building: String) -> void:
	var structure := _structure(building)
	var began := Time.get_ticks_usec()
	structure.graph.solve()
	var spent := (Time.get_ticks_usec() - began) / 1000.0
	_check(structure.graph.islands.is_empty(), building + " has loose shards")
	print("%s: %.0f kg, solved in %.2f ms" % [building, structure.total_mass, spent])
	structure.graph.restore()
	structure.graph.solve(1.0 / 0.75)
	_check(structure.graph.overloaded.is_empty(), building + " can hardly carry itself")
	structure.free_bodies()


func _test_house_without_a_wall() -> void:
	var structure := _structure("test_house")
	for shard in structure.center.size():
		if structure.center[shard].z > 1.7 and structure.center[shard].y < 1.2:
			structure.graph.standing[shard] = 0
	structure.graph.solve()
	var fallen := 0
	for island in structure.graph.islands:
		fallen += island.size()
	print(
		(
			"house without the foot of the front wall: %d shards loose, %d bonds overloaded"
			% [fallen, structure.graph.overloaded.size()]
		)
	)
	_check(fallen + structure.graph.overloaded.size() > 0, "a house without a wall must suffer")
	structure.free_bodies()
