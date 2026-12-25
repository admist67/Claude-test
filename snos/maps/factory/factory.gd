class_name FactoryMap
extends WorksMap
## The brickworks: halls along a slab road, a brick yard under a gantry crane, a siding, a fuel depot.

const GROUND := preload("res://maps/factory/yard_ground.gdshader")
const AREA := Rect2(-60, -72, 120, 134)
const TUFTS := 5200
const HERBS_IN := 620
const OUTSIDE := 1700
## Groups of trees outside the fence, and trees in each.
const GROVES := 44
const GROVE := Vector2i(3, 8)
const TREE_KINDS: Array[String] = ["birch", "linden", "birch", "poplar"]


func _init() -> void:
	yard = FactoryLayout.YARD
	paints = FactoryLayout.PAINTS
	roofed = FactoryLayout.ROOFED
	weedy = FactoryLayout.WEEDY
	overhead = FactoryLayout.OVERHEAD
	mirrored = FactoryLayout.MIRRORED
	slim = FactoryLayout.SLIM


func ground() -> ShaderMaterial:
	if _look:
		return _look
	_look = ShaderMaterial.new()
	_look.shader = GROUND
	SurfaceLibrary.set_maps(_look, "asphalt", "asphalt_map", "asphalt_normal", "")
	SurfaceLibrary.set_maps(_look, "concrete", "slab_map", "slab_normal", "")
	SurfaceLibrary.set_maps(_look, "gravel", "gravel_map", "gravel_normal", "")
	SurfaceLibrary.set_maps(_look, "turf", "turf_map", "turf_normal", "")
	_look.set_shader_parameter("marks_map", load(SurfaceLibrary.TEXTURES + "yard_marks.webp"))
	var fields := PackedVector4Array()
	for box in FactoryLayout.SLABS:
		fields.append(Vector4(box.position.x, box.position.y, box.end.x, box.end.y))
	_look.set_shader_parameter("slab_fields", fields)
	_show_sky_in_puddles(StyleVariants.named(look))
	return _look


func build(site: Demolition) -> void:
	_begin(site, AREA, FactoryLayout.HALLS.size() + FactoryLayout.THINGS.size() + 170)
	for spot: Array in FactoryLayout.GROUND:
		var box := Rect2(spot[1], spot[2], spot[3] - spot[1], spot[4] - spot[2])
		_plan.paint(spot[0], box, spot[5], spot[6])
	await _breathe()
	var pylons: Array[Structure] = []
	var substation: Structure
	for thing: Array in FactoryLayout.HALLS:
		var hall := await _put(thing)
		if thing[0] == "pylon":
			pylons.append(hall)
		elif thing[0] == "substation":
			substation = hall
	for thing: Array in FactoryLayout.THINGS:
		await _put(thing)
	await _stack_bricks()
	await _lay_track()
	await _fence_in()
	await _hang_wires(pylons, substation)
	for heap: Array in FactoryLayout.HEAPS:
		_pour(heap)
	_show_plan()
	_grow_inside(TUFTS, HERBS_IN)
	_grow_in_joints()
	_grow_outside(OUTSIDE)
	_show_wild()
	await _breathe()
	_grow_woods()
	site.blasted.connect(_greenery.mow)
	progressed.emit(1.0)


func _stack_bricks() -> void:
	for row: Array in FactoryLayout.BRICK_ROWS:
		for i in (row[4] as int) * (row[5] as int):
			if i in row[6]:
				continue
			var column: int = i % row[4]
			var x: float = row[0] + column * row[2] + _random.randf_range(-0.04, 0.04)
			var z: float = row[1] + i / (row[4] as int) * row[3] + _random.randf_range(-0.03, 0.03)
			await _put(["brick_stack", x, z, _random.randf_range(-2.0, 2.0), ""])


func _lay_track() -> void:
	var z := FactoryLayout.TRACK_FROM
	while z > FactoryLayout.YARD.position.y:
		await _put(["track", FactoryLayout.TRACK_X, z, 90, ""])
		z -= FactoryLayout.TRACK_PIECE


func _fence_in() -> void:
	for side: String in FactoryLayout.FENCE:
		var line: Array = FactoryLayout.FENCE[side]
		var along := Basis(Vector3.UP, deg_to_rad(line[2])) * Vector3.RIGHT
		for i: int in line[3]:
			if i in FactoryLayout.GONE[side]:
				continue
			var kind := "fence_broken" if i in FactoryLayout.BROKEN[side] else "fence_panel"
			var at := Vector3(line[0], 0, line[1]) + along * i * FactoryLayout.PANEL
			await _put([kind, at.x, at.z, line[2], ""])


func _hang_wires(pylons: Array[Structure], substation: Structure) -> void:
	var lamps: Array[Structure] = []
	for spot: Array in FactoryLayout.LAMPS:
		lamps.append(await _put(["lamp_mast", spot[0], spot[1], spot[2], ""]))
	for i in FactoryLayout.ROAD_LAMPS - 1:
		for spot in FactoryLayout.LAMP_WIRES:
			_wires.hang(_on(lamps[i], spot), _on(lamps[i + 1], spot), 0.5)
	var ends: Array[Vector3] = []
	for spot in FactoryLayout.PYLON_WIRES:
		_wires.hang(_on(pylons[0], spot), _on(pylons[1], spot), 0.8)
		ends.append(pylons[1].place * spot)
	for i in FactoryLayout.SUBSTATION_WIRES:
		var spot := FactoryLayout.PYLON_WIRES[i]
		_wires.hang(_on(pylons[0], spot), _on(substation, FactoryLayout.SUBSTATION_WIRES[i]), 0.6)
	add_child(FarView.new(ends))


## Grass between the slabs of the road, more of it towards the end where nobody drives.
func _grow_in_joints() -> void:
	for lane in FactoryLayout.LANES:
		var z := FactoryLayout.YARD.end.y
		while z > FactoryLayout.ROAD_END:
			var chance := lerpf(0.5, 0.12, smoothstep(FactoryLayout.ROAD_END, 30.0, z))
			if absf(lane) >= FactoryLayout.ROAD:
				chance += 0.3
			var at := Vector2(lane + _random.randf_range(-0.05, 0.05), z)
			if _random.randf() < chance and _plan.is_free(at):
				_plant("tuft", at, 0.5)
			z -= _random.randf_range(0.25, 0.7)


## Trees outside the fence. They are only a view, nobody gets there.
func _grow_woods() -> void:
	for grove in GROVES:
		var angle := TAU * (grove + _random.randf()) / GROVES
		var away := 72.0 + 62.0 * pow(_random.randf(), 1.4)
		var middle := Vector2(sin(angle) * away, cos(angle) * away * 1.05 - 6.0)
		for i in _random.randi_range(GROVE.x, GROVE.y):
			var aside := Vector2(_random.randf_range(3.0, 11.0), 0).rotated(_random.randf() * TAU)
			if not _is_open(middle + aside):
				var kind := TREE_KINDS[(grove + i / 3) % TREE_KINDS.size()]
				_plant(kind + "_far", middle + aside, 1.2)
	for kind: String in ["birch", "linden", "poplar"]:
		_greenery.grow(kind + "_far", Greenery.far_tree(kind + "_far"), 0.0)


## Where the woods leave the view free: the road, the rails, the power line, the works beyond.
func _is_open(at: Vector2) -> bool:
	for box in FactoryLayout.CLEARINGS:
		if box.has_point(at):
			return true
	return false
