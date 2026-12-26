class_name WorksMap
extends GameMap
## A fenced yard with buildings and things in it: the brickworks and the building site. Puts them up
## a few at a time, lets weeds grow where nobody treads and shows the biggest in the puddles.

const PLANTS := "res://maps/village/plants/"
const TUFT := "res://maps/village/style/grass_1.glb"
## kind -> how far it is drawn.
const WILD := {"tuft": 38.0, "meadow": 32.0, "nettle": 32.0, "burdock": 28.0}
const HERBS: Array[String] = ["meadow", "nettle", "meadow", "burdock"]
const BEYOND := 14.0  # metres round the fence
## Metres between plants along a wall, about.
const WALL_STEP := 0.55
const FRAMES_AT_ONCE := 40.0  # milliseconds of building between two frames
const MIRROR_EVERY := 0.4
## So many buildings the shader of the ground mirrors, see mirror.gdshaderinc.
const MIRRORS := 11

## The west, north, east and south fence.
var yard := Rect2()
## Name of a paint -> surfaces it takes the place of.
var paints: Dictionary = {"": {}}
## Under these the ground is dry; weeds grow round them.
var roofed: Array[String] = []
## Weeds grow round these too.
var weedy: Array[String] = []
## One can walk and grass can grow below these.
var overhead: Array[String] = []
## What the puddles show upside down: how it looks from afar, alpha is how much of it is windows.
var mirrored: Dictionary = {}
## Things whose top is narrower than their foot.
var slim: Array[String] = []

var _look: ShaderMaterial
var _plan: GroundPlan
var _greenery := Greenery.new()
var _wires: Wires
var _random := RandomNumberGenerator.new()
var _site: Demolition
var _count := 0
var _done := 0
var _since := 0
var _mirrors: Array[Structure] = []
var _mirror_top: PackedVector3Array = []
var _mirror_due := MIRROR_EVERY


## Tight box round a building in its own space: Blueprint.box is made of spheres and too wide here.
static func outline(plan: Blueprint) -> AABB:
	var box := AABB(plan.center[0] + plan.hull[plan.hull_first[0]], Vector3.ZERO)
	for shard in plan.shard_count:
		for corner in range(plan.hull_first[shard], plan.hull_first[shard + 1]):
			box = box.expand(plan.center[shard] + plan.hull[corner])
	return box


func restore() -> void:
	_greenery.restore()
	_wires.restore()


## `area` is where the ground is painted, `steps` how many things are going to be put.
func _begin(site: Demolition, area: Rect2, steps: int) -> void:
	_site = site
	_random.seed = 23
	_plan = GroundPlan.new(area)
	add_child(_greenery)
	_wires = Wires.new(site)
	add_child(_wires)
	_count = steps
	_since = Time.get_ticks_msec()


## Once everything stands.
func _show_plan() -> void:
	_show_mirrored()
	var area := _plan.area
	_look.set_shader_parameter("plan_map", _plan.picture())
	_look.set_shader_parameter(
		"plan_area", Vector4(area.position.x, area.position.y, area.size.x, area.size.y)
	)


func _show_sky_in_puddles(sky: Dictionary) -> void:
	for key: String in ["zenith", "middle", "horizon", "glow", "cloud_light", "cloud_dark"]:
		_look.set_shader_parameter(key, sky[key])
	var clouds: String = sky.get("clouds", "clouds")
	_look.set_shader_parameter("clouds", load(SurfaceLibrary.TEXTURES + clouds + ".webp"))
	var way := Vector3.FORWARD.rotated(Vector3.RIGHT, deg_to_rad(sky.elevation))
	_look.set_shader_parameter("to_sun", way.rotated(Vector3.UP, -deg_to_rad(sky.azimuth)))
	_look.set_shader_parameter("sun_light", sky.sun)


func _breathe() -> void:
	_done += 1
	if Time.get_ticks_msec() - _since > FRAMES_AT_ONCE:
		progressed.emit(minf(_done / float(_count), 0.98))
		await get_tree().process_frame
		_since = Time.get_ticks_msec()


## A thing is [building, x, z, degrees, paint].
func _put(thing: Array) -> Structure:
	var turn := Basis(Vector3.UP, deg_to_rad(thing[3]))
	var at := Transform3D(turn, Vector3(thing[1], 0, thing[2]))
	var structure := _site.add_building(thing[0], at, paints[thing[4]])
	_settle(thing[0], at * outline(structure.blueprint))
	if mirrored.has(thing[0]) and _mirrors.size() < MIRRORS:
		_mirrors.append(structure)
	await _breathe()
	return structure


## The ground and the weeds round something that has been put there.
func _settle(kind: String, box: AABB) -> void:
	var foot := Rect2(box.position.x, box.position.z, box.size.x, box.size.z)
	if kind in roofed:
		_plan.paint(GroundPlan.TURF, foot.grow(0.3), 0.8, 0.62)
		_plan.paint(GroundPlan.TURF, foot.grow(-0.4), 0.5, 0.0)
		_plan.paint(GroundPlan.WATER, foot.grow(-0.4), 0.8, 0.0)
	if kind not in overhead:
		_plan.take(foot)
	if kind in roofed or kind in weedy:
		_grow_along(foot)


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


func _spot_in(box: Rect2) -> Vector2:
	return Vector2(
		_random.randf_range(box.position.x, box.end.x),
		_random.randf_range(box.position.y, box.end.y)
	)


## Wherever there is turf in the yard.
func _grow_inside(tufts: int, herbs: int) -> void:
	for i in tufts + herbs:
		var at := _spot_in(yard)
		if _random.randf() < smoothstep(0.35, 0.8, _plan.turf_at(at)) and _plan.is_free(at):
			if i < tufts:
				_plant("tuft", at, 0.85)
			else:
				_plant(HERBS[i % 4], at, 0.9)


## What shows through the gate and the holes in the fence.
func _grow_outside(plants: int) -> void:
	var around := yard.grow(BEYOND)
	for i in plants:
		var at := _spot_in(around)
		if not yard.has_point(at) and _plan.is_free(at) and _plan.turf_at(at) > 0.6:
			_plant("tuft" if i % 5 else "meadow", at)


func _show_wild() -> void:
	for kind: String in WILD:
		var path := TUFT if kind == "tuft" else PLANTS + kind + ".glb"
		_greenery.grow(kind, Greenery.mesh_from(path), WILD[kind])


func _process(delta: float) -> void:
	_mirror_due -= delta
	if _mirror_due < 0.0:
		_mirror_due = MIRROR_EVERY
		_watch_mirrored()


func _show_mirrored() -> void:
	var kinds: Array[String] = []
	var boxes: Array[AABB] = []
	for structure in _mirrors:
		kinds.append(structure.blueprint.name)
		boxes.append(structure.place * outline(structure.blueprint))
	_mirror(kinds, boxes)


func _mirror(kinds: Array[String], boxes: Array[AABB]) -> void:
	var low := PackedVector3Array()
	var colors := PackedColorArray()
	for i in kinds.size():
		var box := boxes[i]
		if kinds[i] in slim:
			var side := Vector3(1, 0, 1) * box.size * 0.16
			box = AABB(box.position + side, box.size - side * 2.0)
		low.append(Vector3(box.position.x, -1.0, box.position.z))
		_mirror_top.append(box.end)
		colors.append(mirrored[kinds[i]])
	_look.set_shader_parameter("solid_low", low)
	_look.set_shader_parameter("solid_high", _mirror_top)
	_look.set_shader_parameter("solid_color", colors)


## A building that comes down sinks in the puddles too.
func _watch_mirrored() -> void:
	var tops := _mirror_top.duplicate()
	for i in tops.size():
		var left := 1.0 - _mirrors[i].lost_mass / _mirrors[i].total_mass
		tops[i].y *= left
	_look.set_shader_parameter("solid_high", tops)
