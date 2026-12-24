class_name FactoryMap
extends GameMap
## The brickworks: halls along a slab road, a brick yard under a gantry crane, a siding, a fuel depot.

const PLANTS := "res://maps/village/plants/"
const TUFT := "res://maps/village/style/grass_1.glb"
const GROUND := preload("res://maps/factory/yard_ground.gdshader")
const AREA := Rect2(-60, -72, 120, 134)
## kind -> how far it is drawn.
const WILD := {"tuft": 38.0, "meadow": 32.0, "nettle": 32.0, "burdock": 28.0}
const TUFTS := 5200
const HERBS := 620
const OUTSIDE := 1700
const BEYOND := 14.0  # metres round the fence
## Metres between plants along a wall, about.
const WALL_STEP := 0.55
## Groups of trees outside the fence, and trees in each.
const GROVES := 44
const GROVE := Vector2i(3, 8)
const TREE_KINDS: Array[String] = ["birch", "linden", "birch", "poplar"]
const FRAMES_AT_ONCE := 40.0  # milliseconds of building between two frames
const MIRROR_EVERY := 0.4

var _look: ShaderMaterial
var _plan: GroundPlan
var _greenery := Greenery.new()
var _wires: Wires
var _random := RandomNumberGenerator.new()
var _site: Demolition
var _count := 0
var _done := 0
var _since := 0
var _mirrored: Array[Structure] = []
var _mirror_top: PackedVector3Array = []
var _mirror_due := MIRROR_EVERY


## Tight box round a building in its own space: Blueprint.box is made of spheres and too wide here.
static func outline(plan: Blueprint) -> AABB:
	var box := AABB(plan.center[0] + plan.hull[plan.hull_first[0]], Vector3.ZERO)
	for shard in plan.shard_count:
		for corner in range(plan.hull_first[shard], plan.hull_first[shard + 1]):
			box = box.expand(plan.center[shard] + plan.hull[corner])
	return box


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


func _show_sky_in_puddles(sky: Dictionary) -> void:
	for key: String in ["zenith", "middle", "horizon", "glow", "cloud_light", "cloud_dark"]:
		_look.set_shader_parameter(key, sky[key])
	_look.set_shader_parameter("clouds", load(SurfaceLibrary.TEXTURES + sky.clouds + ".webp"))
	var way := Vector3.FORWARD.rotated(Vector3.RIGHT, deg_to_rad(sky.elevation))
	_look.set_shader_parameter("to_sun", way.rotated(Vector3.UP, -deg_to_rad(sky.azimuth)))
	_look.set_shader_parameter("sun_light", sky.sun)


func build(site: Demolition) -> void:
	_site = site
	_random.seed = 23
	_plan = GroundPlan.new(AREA)
	add_child(_greenery)
	_wires = Wires.new(site)
	add_child(_wires)
	_count = FactoryLayout.HALLS.size() + FactoryLayout.THINGS.size() + 170
	_since = Time.get_ticks_msec()
	for spot: Array in FactoryLayout.GROUND:
		var box := Rect2(spot[1], spot[2], spot[3] - spot[1], spot[4] - spot[2])
		_plan.paint(spot[0], box, spot[5], spot[6])
	await _breathe()
	var pylons: Array[Structure] = []
	var substation: Structure
	for thing: Array in FactoryLayout.HALLS:
		var hall := await _put(thing)
		if FactoryLayout.MIRRORED.has(thing[0]):
			_mirrored.append(hall)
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
	_show_mirrored()
	_look.set_shader_parameter("plan_map", _plan.picture())
	_look.set_shader_parameter(
		"plan_area",
		Vector4(_plan.area.position.x, _plan.area.position.y, _plan.area.size.x, _plan.area.size.y)
	)
	_grow_wild()
	await _breathe()
	_grow_woods()
	site.blasted.connect(_greenery.mow)
	progressed.emit(1.0)


func restore() -> void:
	_greenery.restore()
	_wires.restore()


func _breathe() -> void:
	_done += 1
	if Time.get_ticks_msec() - _since > FRAMES_AT_ONCE:
		progressed.emit(minf(_done / float(_count), 0.98))
		await get_tree().process_frame
		_since = Time.get_ticks_msec()


func _put(thing: Array) -> Structure:
	var turn := Basis(Vector3.UP, deg_to_rad(thing[3]))
	var at := Transform3D(turn, Vector3(thing[1], 0, thing[2]))
	var structure := _site.add_building(thing[0], at, FactoryLayout.PAINTS[thing[4]])
	var box := at * outline(structure.blueprint)
	var foot := Rect2(box.position.x, box.position.z, box.size.x, box.size.z)
	var kind: String = thing[0]
	if kind in FactoryLayout.ROOFED:
		_plan.paint(GroundPlan.TURF, foot.grow(0.3), 0.8, 0.62)
		_plan.paint(GroundPlan.TURF, foot.grow(-0.4), 0.5, 0.0)
		_plan.paint(GroundPlan.WATER, foot.grow(-0.4), 0.8, 0.0)
	if kind not in FactoryLayout.OVERHEAD:
		_plan.take(foot)
	if kind in FactoryLayout.ROOFED or kind in FactoryLayout.WEEDY:
		_grow_along(foot)
	await _breathe()
	return structure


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


func _on(structure: Structure, spot: Vector3) -> Dictionary:
	return structure.ride_nearest(structure.place * spot)


func _pour(heap: Array) -> void:
	var mound := Heap.new(heap[2], heap[3], heap[4])
	mound.position = Vector3(heap[0], 0, heap[1])
	add_child(mound)
	var bare: float = heap[2] * 0.75
	_plan.take(Rect2(heap[0], heap[1], 0, 0).grow(bare))


func _plant(kind: String, at: Vector2, size := 1.0) -> void:
	var grown := size * _random.randf_range(0.75, 1.2)
	var turn := Basis(Vector3.UP, _random.randf() * TAU).scaled(Vector3.ONE * grown)
	_greenery.plant(kind, Transform3D(turn, Vector3(at.x, 0, at.y)))


## Weeds love walls: nobody treads there and the roof waters them.
func _grow_along(foot: Rect2) -> void:
	var box := foot.grow(0.28)
	var round_length := 2.0 * (box.size.x + box.size.y)
	var at := _random.randf() * WALL_STEP
	while at < round_length:
		if _random.randf() < 0.55:
			_plant_weed(_on_edge(box, at))
		at += WALL_STEP * _random.randf_range(0.6, 1.4)


func _on_edge(box: Rect2, at: float) -> Vector2:
	var wide := box.size.x
	var deep := box.size.y
	if at < wide:
		return box.position + Vector2(at, 0)
	if at < wide + deep:
		return box.position + Vector2(wide, at - wide)
	if at < 2.0 * wide + deep:
		return box.end - Vector2(at - wide - deep, 0)
	return box.end - Vector2(wide, at - 2.0 * wide - deep)


func _plant_weed(at: Vector2) -> void:
	var lot := _random.randf()
	if lot < 0.72:
		_plant("tuft", at, 0.8)
	elif lot < 0.84:
		_plant("meadow", at, 0.75)
	elif lot < 0.94:
		_plant("nettle", at, 0.8)
	else:
		_plant("burdock", at, 0.85)


func _grow_wild() -> void:
	var yard := FactoryLayout.YARD
	for i in TUFTS + HERBS:
		var at := Vector2(
			_random.randf_range(yard.position.x, yard.end.x),
			_random.randf_range(yard.position.y, yard.end.y)
		)
		if _random.randf() < smoothstep(0.35, 0.8, _plan.turf_at(at)) and _plan.is_free(at):
			if i < TUFTS:
				_plant("tuft", at, 0.85)
			else:
				_plant(["meadow", "nettle", "meadow", "burdock"][i % 4], at, 0.9)
	_grow_in_joints()
	var around := yard.grow(BEYOND)
	for i in OUTSIDE:  # what shows through the gate and the holes in the fence
		var at := Vector2(
			_random.randf_range(around.position.x, around.end.x),
			_random.randf_range(around.position.y, around.end.y)
		)
		if not yard.has_point(at) and _plan.is_free(at) and _plan.turf_at(at) > 0.6:
			_plant("tuft" if i % 5 else "meadow", at)
	for kind: String in WILD:
		var path := TUFT if kind == "tuft" else PLANTS + kind + ".glb"
		_greenery.grow(kind, Greenery.mesh_from(path), WILD[kind])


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


func _process(delta: float) -> void:
	_mirror_due -= delta
	if _mirror_due < 0.0:
		_mirror_due = MIRROR_EVERY
		_watch_mirrored()


func _show_mirrored() -> void:
	var low := PackedVector3Array()
	var colors := PackedColorArray()
	for structure in _mirrored:
		var box := structure.place * outline(structure.blueprint)
		if structure.blueprint.name in FactoryLayout.SLIM:
			var side := Vector3(1, 0, 1) * box.size * 0.16
			box = AABB(box.position + side, box.size - side * 2.0)
		low.append(Vector3(box.position.x, -1.0, box.position.z))
		_mirror_top.append(box.end)
		colors.append(FactoryLayout.MIRRORED[structure.blueprint.name])
	_look.set_shader_parameter("solid_low", low)
	_look.set_shader_parameter("solid_high", _mirror_top)
	_look.set_shader_parameter("solid_color", colors)


## A building that comes down sinks in the puddles too.
func _watch_mirrored() -> void:
	var tops := _mirror_top.duplicate()
	for i in tops.size():
		var left := 1.0 - _mirrored[i].lost_mass / _mirrored[i].total_mass
		tops[i].y *= left
	_look.set_shader_parameter("solid_high", tops)
