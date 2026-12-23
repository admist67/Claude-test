extends GameMap
## Lipovka: one street, eight homesteads, a farm yard and a square with the water tower.

const PLANTS := "res://maps/village/plants/"
const AREA := Rect2(-40, -100, 80, 134)
## kind -> how far it is drawn.
const GARDEN := {
	"cabbage": 34.0,
	"potato": 34.0,
	"sunflower": 60.0,
	"corn": 42.0,
	"flowers": 34.0,
	"tomato": 34.0,
	"nettle": 30.0,
	"burdock": 26.0,
	"meadow": 30.0,
	"ridge": 48.0,
}
const TALL := ["corn", "tomato"]
const TUFTS := 5200
const MEADOW := 520
const WEEDS := 260
const WOODS := 150
const FRAMES_AT_ONCE := 40.0  # milliseconds of building between two frames

var _ground: YardMap
var _greenery := Greenery.new()
var _wires: Wires
var _random := RandomNumberGenerator.new()
var _site: Demolition
var _count := 0
var _done := 0
var _since := 0


func build(site: Demolition) -> void:
	_site = site
	_random.seed = 11
	_ground = YardMap.new(AREA)
	add_child(_greenery)
	_wires = Wires.new(site)
	add_child(_wires)
	_count = 60 + VillageLayout.ROADSIDE.size()
	for lot: Dictionary in VillageLayout.LOTS:
		_count += (lot.things as Array).size()
	_since = Time.get_ticks_msec()
	var houses: Array[Structure] = []
	for lot: Dictionary in VillageLayout.LOTS:
		houses.append(await _build_lot(lot))
	for thing: Array in VillageLayout.ROADSIDE:
		await _put(thing, Transform3D.IDENTITY)
	await _hang_wires(houses)
	_ground.show_on(SurfaceLibrary.solid("ground"))
	_grow_wild()
	_grow_woods()
	site.blasted.connect(_greenery.mow)
	progressed.emit(1.0)


func restore() -> void:
	_greenery.restore()
	_wires.restore()


func _put(thing: Array, space: Transform3D) -> Structure:
	var turn := Basis(Vector3.UP, deg_to_rad(thing[3]))
	var at := space * Transform3D(turn, Vector3(thing[1], 0, thing[2]))
	var structure := _site.add_building(thing[0], at, VillageLayout.PAINTS[thing[4]])
	if structure.box.size.y < 3.2 or structure.blueprint.center.size() > 60:  # not under trees
		_ground.take(structure.box.grow(-0.1))
	_done += 1
	if Time.get_ticks_msec() - _since > FRAMES_AT_ONCE:
		progressed.emit(minf(_done / float(_count), 0.98))
		await get_tree().process_frame
		_since = Time.get_ticks_msec()
	return structure


## Returns the house of the lot, it is always the first thing there.
func _build_lot(lot: Dictionary) -> Structure:
	var space := VillageLayout.frame(lot)
	var house: Structure = null
	for thing: Array in lot.things:
		var structure := await _put(thing, space)
		if house == null:
			house = structure
	var wide: float = lot.get("wide", VillageLayout.LOT)
	for piece: Array in lot.front:
		await _put([piece[0], piece[1], 0.0, 0, lot.fence], space)
	var next: float = VillageLayout.LOT * 0.25
	for i in 5:  # to the neighbour, on the side farther from the entrance
		var kind := "fence_picket" if i == 0 else "fence_board"
		var side := 1.0 if lot.side == "west" else -1.0
		var turned := 90.0 if side > 0.0 else 90.0
		await _put([kind, wide * 0.5 * side, -i * next, turned, lot.fence], space)
	for i in roundi(wide / next):
		await _put(["fence_rails", -wide * 0.5 + i * next, -VillageLayout.DEEP, 0, ""], space)
	for way: Array in lot.paths:
		var from := space * Vector3(way[0], 0, way[1])
		var to := space * Vector3(way[2], 0, way[3])
		_ground.path(Vector2(from.x, from.z), Vector2(to.x, to.z), way[4])
	for bed: Array in lot.beds:
		_plant_bed(bed, space)
	for row: Array in lot.flowers:
		var x: float = row[0]
		while x <= row[1]:
			_plant("flowers", space * Vector3(x, 0, row[2] + _random.randf_range(-0.15, 0.15)))
			x += 0.5
	return house


func _plant(kind: String, at: Vector3, size := 1.0, turn := INF) -> void:
	var angle := _random.randf() * TAU if turn == INF else turn
	var grown := size * _random.randf_range(0.8, 1.15)
	_greenery.plant(kind, Transform3D(Basis(Vector3.UP, angle).scaled(Vector3.ONE * grown), at))


## Ridges along the street with something growing on each, sunflowers at the end of the bed.
func _plant_bed(bed: Array, space: Transform3D) -> void:
	var low := space * Vector3(bed[0], 0, bed[2])
	var high := space * Vector3(bed[1], 0, bed[3])
	_ground.dig(Rect2(low.x, low.z, 0, 0).expand(Vector2(high.x, high.z)))
	var crops: Array = bed[4]
	var z: float = bed[2] + 0.5
	var row := 0
	var turn := space.basis.get_euler().y
	while z < bed[3] - 0.3:
		var x: float = bed[0] + 0.5
		while x < bed[1]:
			var ridge := Transform3D(space.basis, space * Vector3(x, 0, z))
			_greenery.plant("ridge", ridge)
			x += 1.0
		var crop: String = crops[row * crops.size() / maxi(ceili((bed[3] - bed[2]) / 0.95), 1)]
		var step := 0.42 if crop == "potato" else 0.52
		x = bed[0] + 0.3
		while x < bed[1] - 0.2:
			if _random.randf() < 0.9:
				_plant(crop, space * Vector3(x, 0.13, z + _random.randf_range(-0.05, 0.05)))
			x += step
		z += 0.95
		row += 1
	var end: float = bed[0] + 0.4
	while end < bed[1]:
		if _random.randf() < 0.55:
			_plant("sunflower", space * Vector3(end, 0, bed[2] + 0.05), 1.0, turn)
		end += 0.8


func _hang_wires(houses: Array[Structure]) -> void:
	var poles: Array[Structure] = []
	for i in VillageLayout.POLES.size():
		var kind := "pole_lamp" if i % 2 else "pole"
		poles.append(
			await _put([kind, VillageLayout.POLE_X, VillageLayout.POLES[i], 0, ""], Transform3D())
		)
	for i in poles.size() - 1:
		for spot in VillageLayout.INSULATORS:
			_wires.hang(_on(poles[i], spot), _on(poles[i + 1], spot), 0.55)
	for link: Array in VillageLayout.TO_HOUSES:
		var lot: Dictionary = VillageLayout.LOTS[link[1]]
		var point: Vector3 = VillageLayout.frame(lot) * (link[2] as Vector3)
		var spot := VillageLayout.INSULATORS[0 if lot.side == "west" else 2]
		_wires.hang(_on(poles[link[0]], spot), _site.ride_nearest(houses[link[1]], point), 0.35)


func _on(pole: Structure, spot: Vector3) -> Dictionary:
	return _site.ride_nearest(pole, pole.place * spot)


func _grow_wild() -> void:
	var road := func(z: float) -> float: return -0.71 + 0.9 * sin(z * 0.055 + 0.4)
	for i in TUFTS + MEADOW + WEEDS:
		var at := Vector2(
			_random.randf_range(AREA.position.x, AREA.end.x),
			_random.randf_range(AREA.position.y, AREA.end.y)
		)
		if absf(at.x - road.call(at.y)) < 2.3 or not _ground.grows_at(at):
			continue
		var spot := Vector3(at.x, 0, at.y)
		if i < TUFTS:
			_plant("tuft", spot, 0.85)
		elif i < TUFTS + MEADOW:
			_plant("meadow", spot)
		else:
			_plant("nettle" if i % 3 else "burdock", spot)
	for lot: Dictionary in VillageLayout.LOTS:  # weeds love fences
		var space := VillageLayout.frame(lot)
		var wide: float = lot.get("wide", VillageLayout.LOT)
		for i in 26:
			var x := _random.randf_range(-0.5, 0.5) * wide
			var z := 0.35 if i % 2 else -VillageLayout.DEEP + 0.4
			var spot := space * Vector3(x, 0, z)
			if _ground.grows_at(Vector2(spot.x, spot.z)):
				_plant(["meadow", "nettle", "burdock"][i % 3], spot, 0.8)
	_greenery.grow("tuft", _mesh_of("res://maps/village/style/grass_1.glb"), 38.0)
	for kind: String in GARDEN:
		_greenery.grow(kind, _mesh_of(PLANTS + kind + ".glb"), GARDEN[kind], kind in TALL)


func _mesh_of(path: String) -> Mesh:
	var source: Node3D = load(path).instantiate()
	var node: MeshInstance3D = source.find_children("*", "MeshInstance3D", true, false)[0]
	var mesh := node.mesh
	source.free()
	SurfaceLibrary.dress_mesh(mesh)
	return mesh


## Trees round the village. They are only a view, nobody gets there.
func _grow_woods() -> void:
	var kinds: Array[String] = ["birch", "linden", "poplar", "birch"]
	for i in WOODS:
		var kind := kinds[i % 4]
		var at := Vector2.ZERO
		if i % 3 == 0:
			at = Vector2(_random.randf_range(-60, 60), -104.0 - _random.randf() * 40.0)
		else:
			var side := 1.0 if i % 2 else -1.0
			at = Vector2(
				side * (37.0 + 34.0 * pow(_random.randf(), 1.6)), _random.randf_range(-105, 60)
			)
		if absf(at.x) < 5.0:
			continue
		_plant(kind + "_far", Vector3(at.x, 0, at.y), 1.25)
	for kind: String in ["birch", "linden", "poplar"]:
		var plan := Blueprint.read(kind + "_far")
		ShardCanvas.make_meshes(plan)
		var mesh: ArrayMesh = plan.meshes[Vector2i(0, 1)].duplicate()
		for i in mesh.get_surface_count():
			mesh.surface_set_material(
				i, SurfaceLibrary.solid(plan.mesh_surfaces[Vector2i(0, 1)][i])
			)
		_greenery.grow(kind + "_far", mesh, 0.0)
