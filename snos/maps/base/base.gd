class_name BaseMap
extends WorksMap
## The yard of the brigade on the edge of the town, in the evening: huts, a workshop, what was
## brought home from the orders, the excavator, and a range where every tool may be tried.
## The view behind the menu is built by this too: then nothing can break and all is one mesh.

const GROUND := preload("res://maps/base/base_ground.gdshader")
const AREA := Rect2(-40, -38, 80, 104)
const TUFTS := 2600
const HERBS_IN := 380
const OUTSIDE := 900
## The same for the view, where one sees the front of the yard only.
const VIEW_TUFTS := 900
const VIEW_HERBS := 130
const VIEW_OUTSIDE := 160
## Milliseconds after which a frame of the view has done enough.
const VIEW_AT_ONCE := 3
const GROVES := 30
const GROVE := Vector2i(2, 5)
const TREE_KINDS: Array[String] = ["birch", "poplar", "linden", "birch"]

## Only to be looked at: set it before build(), and give no site.
var is_view := false
var earned := BaseEarned.new()

var _still: Still
var _skins: Dictionary[String, Blueprint] = {}
var _outlines: Dictionary[String, AABB] = {}
var _boxes: Array[AABB] = []
var _kinds: Array[String] = []
var _lights: YardLights
var _garland: Garland


func _init() -> void:
	yard = BaseLayout.YARD
	paints = BaseLayout.PAINTS
	roofed = BaseLayout.ROOFED
	weedy = BaseLayout.WEEDY
	overhead = BaseLayout.OVERHEAD
	mirrored = BaseLayout.MIRRORED
	slim = BaseLayout.SLIM


static func place_of(thing: Array) -> Transform3D:
	var turn := Basis(Vector3.UP, deg_to_rad(thing[3]))
	return Transform3D(turn, Vector3(thing[1], 0, thing[2]))


## Where one stands before the range with a tool to try.
static func trial_start() -> Transform3D:
	return _standing(BaseLayout.TRIAL)


static func _standing(spot: Array) -> Transform3D:
	var turn := Basis(Vector3.UP, deg_to_rad(spot[2]))
	return Transform3D(turn, Vector3(spot[0], 0, spot[1]))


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
	for box in BaseLayout.SLABS:
		fields.append(Vector4(box.position.x, box.position.y, box.end.x, box.end.y))
	while fields.size() < 4:
		fields.append(Vector4(-900, -900, -900, -900))
	_look.set_shader_parameter("slab_fields", fields)
	_show_sky_in_puddles(StyleVariants.named(look))
	return _look


func build(site: Demolition) -> void:
	var things := BaseLayout.YARD_THINGS + BaseLayout.RANGE + _fence()
	_begin(site, AREA, things.size() + 60)
	earned.is_view = is_view
	add_child(earned)  # already now: who leaves halfway takes it along
	_lights = YardLights.new(site, _look)
	if is_view:
		_still = Still.new()
		_still.alike = BaseLayout.ALIKE
		add_child(_still)
		_lights.still = _still
	add_child(_lights)
	for spot: Array in BaseLayout.GROUND:
		var box := Rect2(spot[1], spot[2], spot[3] - spot[1], spot[4] - spot[2])
		_plan.paint(spot[0], box, spot[5], spot[6])
	await _breathe()
	var tracks := TrackPlan.new(_plan.area)
	for lorry: Array in BaseLayout.TRACKS:
		tracks.drive(lorry[3], lorry[0], lorry[1], lorry[2])
		await _breathe()
	_look.set_shader_parameter("tracks_map", tracks.picture())
	for thing: Array in things:
		if not is_view:
			_light_up(thing, await _put(thing))
		elif _is_in_view(thing):
			_add_to_view(thing)
			_light_up(thing, null)
			await _breathe()
	_light_boards()
	_lights.light_ground()
	_leave_unlit()
	if is_view:
		await _still.finish()
		_skins.clear()
		set_process(false)
	await earned.refresh()
	_hang_garland()
	_clear_for_earned()
	_show_plan()
	_grow_inside(VIEW_TUFTS if is_view else TUFTS, VIEW_HERBS if is_view else HERBS_IN)
	await _breathe()
	_grow_outside(VIEW_OUTSIDE if is_view else OUTSIDE)
	_show_wild()
	await _breathe()
	add_child(CityView.new(BaseLayout.TOWN, BaseLayout.TOWN_CRANES, BaseLayout.STREET))
	_grow_woods()
	if site:
		site.blasted.connect(_greenery.mow)
	progressed.emit(1.0)


## No frame may take long while the buttons of the menu are in front.
func _breathe() -> void:
	if not is_view:
		await super()
	elif Time.get_ticks_msec() - _since > VIEW_AT_ONCE:
		await get_tree().process_frame
		_since = Time.get_ticks_msec()


func restore() -> void:
	super()
	_lights.restore()
	_garland.restore()


func _show_mirrored() -> void:
	if is_view:
		_mirror(_kinds, _boxes)
	else:
		super()


func _add_to_view(thing: Array) -> void:
	if not _skins.has(thing[0]):
		var skin := Blueprint.skin(thing[0])
		_skins[thing[0]] = skin
		_outlines[thing[0]] = outline(skin)
	var at := place_of(thing)
	var plain: AABB = _outlines[thing[0]] if thing[0] in BaseLayout.BLOCKS else AABB()
	_still.add_building(_skins[thing[0]], paints[thing[4]], at, plain)
	var box := at * _outlines[thing[0]]
	_settle(thing[0], box)
	if mirrored.has(thing[0]) and _kinds.size() < MIRRORS:
		_kinds.append(thing[0])
		_boxes.append(box)


## Nothing of what is behind the camera or beside its narrowest look, nor the gate it looks over.
func _is_in_view(thing: Array) -> bool:
	if thing == BaseLayout.GATE:
		return false
	for view: Array in BaseLayout.VIEWS.values():
		var eyes: Vector3 = view[0]
		var way: Vector3 = ((view[1] - eyes) * Vector3(1, 0, 1)).normalized()
		var to := place_of(thing).origin - eyes
		var ahead := way.dot(to)
		var aside := absf(way.cross(to).y)
		if ahead > -3.0 and aside < ahead * tan(deg_to_rad(BaseLayout.WIDE * 0.5)) + 5.0:
			return true
	return false


func _fence() -> Array:
	var list := [BaseLayout.GATE]
	for side: String in BaseLayout.FENCE:
		var line: Array = BaseLayout.FENCE[side]
		var along := Basis(Vector3.UP, deg_to_rad(line[2])) * Vector3.RIGHT
		for i: int in line[3]:
			var kind := "site_fence"
			if i in BaseLayout.LOOSE.get(side, []):
				kind = "site_fence_loose"
			elif i in BaseLayout.BARE.get(side, []):
				kind = "site_fence_bare"
			var at := Vector3(line[0], 0, line[1]) + along * (i + 0.5) * BaseLayout.PANEL
			list.append([kind, at.x, at.z, line[2], ""])
	return list


## What burns in the evening on a thing of the yard, see BaseLayout.LIGHTS.
func _light_up(thing: Array, holder: Structure) -> void:
	for lamp: Array in BaseLayout.LIGHTS.get(thing[0], []):
		var spot: Vector3 = lamp[1]
		var turn := Basis(Vector3.UP, deg_to_rad(lamp[2]))
		var at := place_of(thing) * Transform3D(turn, spot)
		var rider := _on(holder, spot) if holder else {}
		match lamp[0]:
			"window":
				_lights.light_window(at, lamp[3], rider)
			"mast":
				_lights.burn(at, 0.1, lamp[3], rider)
			"lamp":
				var firm: bool = not is_view or lamp[5]
				var mask := YardLights.LIT | (YardLights.FIRM if firm else 0)
				_lights.hang(at, lamp[3], lamp[4], mask, rider)


## The lamps over the walls with trophies, one light before each wall for all of them, and the one
## over the tea table.
func _light_boards() -> void:
	var places := District.all()
	for i in places.size():
		var spec := BaseShelf.WALLS[places[i].map]
		if not places[i].is_open():
			continue
		var wall := BaseEarned.wall(places[i].map)
		var foot: Vector2 = spec.lamp_at
		for x: float in spec.lamps:
			var bulb := Vector3(x, foot.x, foot.y + 0.55)
			_lights.burn(wall * Transform3D(Basis.IDENTITY, bulb), 0.045, 0.0)
		var before := wall * Transform3D(Basis.IDENTITY, BaseLayout.WALL_LIGHT_AT)
		_lights.shine(before, BaseLayout.WALL_LIGHT, BaseLayout.WALL_POOL, _layers_of(i))
	var over := BaseEarned.nook() * Transform3D(Basis.IDENTITY, BaseNook.LAMP)
	var light := BaseLayout.NOOK_LIGHT
	_lights.hang(over, light, BaseLayout.NOOK_POOL, _layers_of(places.size()))


## In the view every light keeps to its own things.
func _layers_of(place: int) -> int:
	return BaseEarned.layer_of(place) | (0 if is_view else YardLights.LIT)


## Bulbs from post to post; `ends` of the layout say which things hold them and where.
func _hang_garland() -> void:
	_garland = Garland.new(_site)
	add_child(_garland)
	for line: Array in BaseLayout.GARLAND:
		_garland.hang(_end_of(line[0], line[1]), _end_of(line[2], line[3]), line[4])


func _end_of(number: int, spot: Vector3) -> Dictionary:
	if number == BaseLayout.TO_NOOK:
		return {"point": BaseEarned.nook() * spot}
	var thing: Array = BaseLayout.YARD_THINGS[number]
	if is_view:
		return {"point": place_of(thing) * spot}
	return _on(_site.structures[number], spot)


## Lamps do not count for the ground and what grows on it: there every light costs most.
func _leave_unlit() -> void:
	var floor := get_parent().get_node_or_null("Ground") as VisualInstance3D
	if floor:
		floor.layers = YardLights.UNLIT


## Neither grass nor ruts under what does not break.
func _clear_for_earned() -> void:
	_clear(BaseEarned.digger(), Rect2(-1.6, -2.4, 3.2, 5))
	_clear(BaseEarned.nook(), BaseLayout.NOOK_FOOT)
	for map in BaseShelf.WALLS:
		_clear(BaseEarned.wall(map), BaseShelf.WALLS[map].foot)


func _clear(place: Transform3D, foot: Rect2) -> void:
	var low := Vector3(foot.position.x, 0, foot.position.y)
	var at := place * AABB(low, Vector3(foot.size.x, 0.1, foot.size.y))
	_plan.take(Rect2(at.position.x, at.position.z, at.size.x, at.size.z))


## Trees outside the fence. They are only a view, nobody gets there.
func _grow_woods() -> void:
	for grove in GROVES:
		var angle := TAU * (grove + _random.randf()) / GROVES
		var away := 38.0 + 16.0 * _random.randf()
		var middle := Vector2(sin(angle) * away, cos(angle) * away * 0.9 - 2.0)
		for i in _random.randi_range(GROVE.x, GROVE.y):
			var at := (
				middle + Vector2(_random.randf_range(2.0, 7.0), 0).rotated(_random.randf() * TAU)
			)
			if not yard.grow(4.0).has_point(at) and not BaseLayout.ROAD.has_point(at):
				var kind := TREE_KINDS[(grove + i / 3) % TREE_KINDS.size()]
				_plant(kind + "_far", at, 0.95)
	for kind: String in ["birch", "linden", "poplar"]:
		_greenery.grow(kind + "_far", Greenery.far_tree(kind + "_far"), 0.0)
