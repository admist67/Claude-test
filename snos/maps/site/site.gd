class_name SiteMap
extends WorksMap
## A housing estate given up half built: a tower without walls, a crane over it, a brick section in
## its scaffolding, and the lights of the town all round.

const GROUND := preload("res://maps/site/site_ground.gdshader")
const AREA := Rect2(-60, -72, 120, 154)
const TUFTS := 5200
const HERBS_IN := 900
const OUTSIDE := 1900
## Groups of trees between the fence and the town, and trees in each.
const GROVES := 40
const GROVE := Vector2i(3, 7)
const TREE_KINDS: Array[String] = ["birch", "poplar", "linden", "birch"]


func _init() -> void:
	yard = SiteLayout.YARD
	paints = SiteLayout.PAINTS
	roofed = SiteLayout.ROOFED
	weedy = SiteLayout.WEEDY
	overhead = SiteLayout.OVERHEAD
	mirrored = SiteLayout.MIRRORED
	slim = SiteLayout.SLIM


func ground() -> ShaderMaterial:
	if _look:
		return _look
	_look = ShaderMaterial.new()
	_look.shader = GROUND
	SurfaceLibrary.set_maps(_look, "dirt", "dirt_map", "dirt_normal", "")
	SurfaceLibrary.set_maps(_look, "concrete", "slab_map", "slab_normal", "")
	SurfaceLibrary.set_maps(_look, "gravel", "gravel_map", "gravel_normal", "")
	SurfaceLibrary.set_maps(_look, "turf", "turf_map", "turf_normal", "")
	_look.set_shader_parameter("marks_map", load(SurfaceLibrary.TEXTURES + "yard_marks.webp"))
	var fields := PackedVector4Array()
	for box in SiteLayout.SLABS:
		fields.append(Vector4(box.position.x, box.position.y, box.end.x, box.end.y))
	_look.set_shader_parameter("slab_fields", fields)
	_show_sky_in_puddles(StyleVariants.named(look))
	return _look


func build(site: Demolition) -> void:
	_begin(site, AREA, SiteLayout.BUILDINGS.size() + SiteLayout.THINGS.size() + 130)
	for spot: Array in SiteLayout.GROUND:
		var box := Rect2(spot[1], spot[2], spot[3] - spot[1], spot[4] - spot[2])
		_plan.paint(spot[0], box, spot[5], spot[6])
	await _breathe()
	var tracks := TrackPlan.new(_plan.area)
	for lorry: Array in SiteLayout.TRACKS:
		tracks.drive(lorry[3], lorry[0], lorry[1], lorry[2])
		await _breathe()
	_look.set_shader_parameter("tracks_map", tracks.picture())
	for thing: Array in SiteLayout.BUILDINGS + SiteLayout.THINGS:
		await _put(thing)
	await _fence_in()
	await _hang_wires()
	for heap: Array in SiteLayout.HEAPS:
		_pour(heap)
	_show_plan()
	_grow_inside(TUFTS, HERBS_IN)
	_grow_outside(OUTSIDE)
	_show_wild()
	await _breathe()
	add_child(CityView.new())
	_grow_woods()
	site.blasted.connect(_greenery.mow)
	progressed.emit(1.0)


func _fence_in() -> void:
	for side: String in SiteLayout.FENCE:
		var line: Array = SiteLayout.FENCE[side]
		var along := Basis(Vector3.UP, deg_to_rad(line[2])) * Vector3.RIGHT
		for i: int in line[3]:
			var kind := "site_fence"
			if i in SiteLayout.LOOSE[side]:
				kind = "site_fence_loose"
			elif i in SiteLayout.BARE[side]:
				kind = "site_fence_bare"
			var at := Vector3(line[0], 0, line[1]) + along * (i + 0.5) * SiteLayout.PANEL
			await _put([kind, at.x, at.z, line[2], ""])


func _hang_wires() -> void:
	var lamps: Array[Structure] = []
	for spot: Array in SiteLayout.LAMPS:
		lamps.append(await _put(["lamp_mast", spot[0], spot[1], spot[2], ""]))
	for i in lamps.size() - 1:
		for spot in SiteLayout.LAMP_WIRES:
			_wires.hang(_on(lamps[i], spot), _on(lamps[i + 1], spot), 0.6)


## Trees outside the fence. They are only a view, nobody gets there.
func _grow_woods() -> void:
	for grove in GROVES:
		var angle := TAU * (grove + _random.randf()) / GROVES
		var away := 68.0 + 22.0 * pow(_random.randf(), 1.4)
		var middle := Vector2(sin(angle) * away, cos(angle) * away * 1.05 - 6.0)
		for i in _random.randi_range(GROVE.x, GROVE.y):
			var at := (
				middle + Vector2(_random.randf_range(2.0, 9.0), 0).rotated(_random.randf() * TAU)
			)
			if not _is_open(at):
				var kind := TREE_KINDS[(grove + i / 3) % TREE_KINDS.size()]
				_plant(kind + "_far", at, 0.95)
	for kind: String in ["birch", "linden", "poplar"]:
		_greenery.grow(kind + "_far", Greenery.far_tree(kind + "_far"), 0.0)


func _is_open(at: Vector2) -> bool:
	for box in SiteLayout.CLEARINGS:
		if box.has_point(at):
			return true
	return false
