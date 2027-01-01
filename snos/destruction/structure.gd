class_name Structure
extends RefCounted
## One building in the world: its support graph, a still collider per shard, what is cracked.

const GRAVITY := 9.8
const LAYER := 2
## Share of its strength a joint may use in the untouched building.
const BUILT_WITH := 0.44
## What stands in the ground holds this many times better than its own broken section.
const DUG_IN := 4.0
## Share of its toughness that a hollow thing keeps at least.
const HOLLOW := 0.3
const LEFT_STANDING := 0.1
## Share of the mass after whose loss it matters little on which side the next piece goes.
const FIRST_LOSS := 0.01
## A metre straight down in a frame, against 1.0 in a house with walls.
const FRAME_DOWN := 0.2
## Metres past the outermost joint of a section where it still bears.
const TOE := 0.15
const HINGE_STRAIN := 4.0
## A smaller share of the mass than this is only a stump: it does not say where the rest goes over.
const STUB := 0.01
## Above this share of its height the arms of a crane and their ropes hold each other.
const CROWN := 0.75
## The legs of a bridge are at least so many metres from its middle.
const SPAN := 4.0
## Seconds without a loss after which the next blow starts a collapse of its own.
const WOUND_HEALS := 2.5
## Explosions with no more than so many seconds between them shake a building loose together.
const TOGETHER := 1.0
## A building bridges the hole of one explosion up to so many joules, a rocket or a charge. What a
## bomb has above that shakes it loose.
const BRIDGED := 50000.0
## Holes of blasts that are weaker than this only add up by themselves: a salvo is no bomb.
const NO_BOMB := 20000.0
## Points kept of them all, and metres between two of them.
const MOST_WOUNDS := 160
const WOUND_SPOT := 0.7
## What weighs less than this share of an average piece leaves no wound.
const SLIGHT := 0.5
## So many ways are tried in which it might go over, the side of the wound first.
const SIDES := 12

var index := 0
var blueprint: Blueprint
var graph := SupportGraph.new()
var center: PackedVector3Array
var bond_middle: PackedVector3Array
## Number of the first shard and the first element in the canvas.
var shard_ident := 0
var element_ident := 0
## 0 stands with the building, -1 is gone, otherwise the id of the debris it flies with.
var group := PackedInt32Array()
var element_whole := PackedByteArray()
var shapes: Array[RID] = []
var place := Transform3D.IDENTITY
var place_back := Transform3D.IDENTITY
## Everything it consists of, in the world.
var box := AABB()
var bodies: Array[RID] = []
## See pieces().
var bits: Structure
## The ends of its boards that a blade has cut, see Boards. Theirs have numbers in the canvas that
## belonged to others, and each knows how much of that mesh it is; both lists are empty otherwise.
var ends: Structure
var idents := PackedInt32Array()
## x and z of the way its grain runs, y is never negative; from where to where it goes along that.
var trims := PackedVector4Array()
var total_mass := 0.0
## Centre of the untouched building's mass.
var middle := Vector3.ZERO
var lost_mass := 0.0
## When it was last hit, and when it last lost something.
var blown_at := -INF
var wounded_at := -INF
## Joules of the explosions that hurt it together, without what a building bridges. They shake it
## loose until it has come to rest.
var shaken := 0.0
## Points from the middle to where the first pieces were lost.
var wound := Vector3.ZERO
var notch := Notch.new()
## Where a tower leans whose last joints began to open; see side().
var lean := Vector3.ZERO
var needs_solve := false
## Overloaded bonds and the moment they give way.
var failing: Dictionary[int, float] = {}
## Those of them that so many more calculations have to confirm.
var doubts: Dictionary[int, int] = {}
## So many more calculations have to find nothing overloaded before it is at rest.
var settling := 0
## The overloaded bonds of the last answer that hold something with nothing under it.
var bare: Dictionary[int, bool] = {}
## When the last overloaded bond gave way.
var gave_way_at := -INF
## Push that a blow gave to shards that are about to come loose.
var kicks: Dictionary[int, Vector3] = {}

var _space: RID
## Where it lost something lately: a collapse runs from here. One point for each spot.
var _wounds: Dictionary[Vector3i, Vector3] = {}
## Where it was hit since it last stood at rest.
var _blows: Dictionary[Vector3i, Vector3] = {}
var _bridged := 0.0
var _blasted_at := -INF


## Of one that is `loose` nothing stands and nothing holds together.
func _init(plan: Blueprint, at: Transform3D, space: RID, loose := false) -> void:
	blueprint = plan
	place = at
	place_back = at.affine_inverse()
	shapes = plan.shapes
	center = place * plan.center
	group.resize(plan.shard_count)
	_space = space
	if not loose:
		_put_up()


func _put_up() -> void:
	box = place * blueprint.box
	bond_middle = place * blueprint.bond_middle
	element_whole.resize(blueprint.element_count)
	element_whole.fill(1)
	_make_graph()
	_make_bodies()


## What its big shards break into, as a building of its own.
func pieces() -> Structure:
	if blueprint.bits == null:  # it is one of these itself
		return self
	if bits == null:
		bits = Structure.new(blueprint.bits, place, _space, true)
		bits.index = index
		bits.shard_ident = element_ident + blueprint.element_count
		bits.element_whole.resize(blueprint.element_count)
		bits.group.fill(-1)
		bits.total_mass = total_mass
		bits.middle = middle
		bits.graph.lie_loose(bits.center, blueprint.bits.masses())
	return bits


func stand_down(shard: int) -> void:
	graph.standing[shard] = 0
	var early := exp(-lost_mass / (total_mass * FIRST_LOSS))
	var torn := (center[shard] - middle) * graph.mass[shard] * early
	wound += torn
	if not lean.is_zero_approx():
		lean += torn
	lost_mass += graph.mass[shard]
	PhysicsServer3D.body_set_space(bodies[shard], RID())


## An explosion hurt it. A small one that comes alone does not shake it loose.
func shake(energy: float, clock: float) -> void:
	if energy < NO_BOMB:
		return
	var before := _bridged if clock - _blasted_at <= TOGETHER else 0.0
	_bridged = maxf(before, minf(energy, BRIDGED))
	shaken += energy + before - _bridged
	_blasted_at = clock


## Remembers where these shards were. Wounds that have come to rest are forgotten, and so is what
## shook the building before.
func wound_at(points: PackedVector3Array, clock: float) -> void:
	if not is_wounded(clock):
		_wounds.clear()
		_blows.clear()
		shaken = 0.0
		for point in points:
			_blows[Vector3i((point / WOUND_SPOT).floor())] = point
		blown_at = clock
	wounded_at = clock
	for point in points:
		var spot := Vector3i((point / WOUND_SPOT).floor())
		_wounds.erase(spot)  # the newest stand last
		_wounds[spot] = point
	while _wounds.size() > MOST_WOUNDS:
		_wounds.erase(_wounds.keys()[0])


## One more blow while it is still losing pieces from the last one.
func hit_at(point: Vector3, clock: float) -> void:
	if is_wounded(clock):
		_blows[Vector3i((point / WOUND_SPOT).floor())] = point
		blown_at = clock


## An old hole where nothing moves any more does not count.
func is_wounded(clock: float) -> bool:
	if _wounds.is_empty():
		return false
	return clock - maxf(wounded_at, gave_way_at) <= WOUND_HEALS or not failing.is_empty()


## A shelf or a pane held nothing up: without it the building is no weaker.
func is_slight(kilograms: float) -> bool:
	return kilograms < SLIGHT * total_mass / center.size()


func wounds() -> PackedVector3Array:
	return PackedVector3Array(_wounds.values())


func blows() -> PackedVector3Array:
	return PackedVector3Array(_blows.values())


func restore() -> void:
	for shard in blueprint.shard_count:
		if not graph.standing[shard]:
			PhysicsServer3D.body_set_space(bodies[shard], _space)
	graph.restore()
	bits = null
	ends = null
	group.fill(0)
	element_whole.fill(1)
	failing.clear()
	doubts.clear()
	settling = 0
	bare = {}
	gave_way_at = -INF
	_wounds.clear()
	_blows.clear()
	kicks.clear()
	lost_mass = 0.0
	shaken = 0.0
	_bridged = 0.0
	_blasted_at = -INF
	wound = Vector3.ZERO
	notch.clear()
	lean = Vector3.ZERO
	wounded_at = -INF
	needs_solve = false


func free_bodies() -> void:
	for body in bodies:
		PhysicsServer3D.free_rid(body)


## A tower goes over to this side: where it was struck from, like a tree to its notch.
func side() -> Vector3:
	if notch.is_there():
		return notch.way.normalized() * maxf(wound.length(), 1.0)
	return wound if lean.is_zero_approx() else lean


## A tower leans towards its wound: behind it the joints open, nothing is squeezed out there.
func is_back(bond: int) -> bool:
	return blueprint.slender and ((bond_middle[bond] - middle) * Vector3(1, 0, 1)).dot(side()) < 0.0


## A tower breaks where its weight is no longer over what is left of the section or of its legs: the
## joints of the lowest such section, all far overloaded.
func hinge() -> Dictionary[int, float]:
	var joints: Dictionary[int, float] = {}
	if not blueprint.slender:
		return joints
	if lost_mass < total_mass * FIRST_LOSS and notch.shove.is_zero_approx():
		return joints
	var levels := blueprint.cuts.size()
	var above := PackedFloat32Array()
	var moment := PackedVector2Array()
	above.resize(levels)
	moment.resize(levels)
	for shard in center.size():
		if graph.standing[shard]:
			var level := clampi(int(center[shard].y - box.position.y), 0, levels - 1)
			if _is_aside(center[shard]):  # hangs from the jib, however low
				level = levels - 1
			above[level] += graph.mass[shard]
			moment[level] += graph.mass[shard] * _from_middle(center[shard])
	for level in range(levels - 2, -1, -1):
		above[level] += above[level + 1]
		moment[level] += moment[level + 1]
	for level in range(1, int(levels * CROWN) if blueprint.mast else levels):
		var sound := PackedInt32Array()
		var spots := PackedVector2Array()
		for bond in blueprint.cuts[level]:
			if graph.bond_health[bond] > 0.0 and not _is_aside(bond_middle[bond]):
				sound.append(bond)
				spots.append(_from_middle(bond_middle[bond]))
		if sound.is_empty() or above[level] <= total_mass * STUB:
			continue
		var way := _overhang(spots, moment[level] / above[level] + notch.shove)
		if way == Vector2.ZERO:
			continue
		if blueprint.mast:  # the next leg gives way too, on the side of the blast
			var blast := Vector2(wound.x, wound.z).normalized()
			if way.dot(blast) > 0.0:
				way = (way + blast).normalized()
		lean = Vector3(way.x, 0, way.y) * side().length()
		for bond in sound:
			joints[bond] = HINGE_STRAIN
		return joints
	return joints


## Not in the mast of a crane but out on its arms; or between the legs of a bridge, where things only
## hang.
func _is_aside(point: Vector3) -> bool:
	var out := _from_middle(point).length()
	return blueprint.mast and out > Debris.MAST or blueprint.legs and out < SPAN


func _from_middle(point: Vector3) -> Vector2:
	return Vector2(point.x - middle.x, point.z - middle.z)


## To which side the weight hangs out farthest over the joints that carry it; zero if to none.
func _overhang(joints: PackedVector2Array, weight: Vector2) -> Vector2:
	var most := 0.0
	var worst := Vector2.ZERO
	var toward := Vector2(side().x, side().z).angle()
	for i in SIDES:
		var way := Vector2.from_angle(toward + i * TAU / SIDES)
		var edge := -INF
		for spot in joints:
			edge = maxf(edge, spot.dot(way))
		var out := weight.dot(way) - edge - TOE
		if out > most:
			most = out
			worst = way
	return worst


func material_of(shard: int) -> DestructMaterial:
	return Blueprint.materials()[blueprint.material[shard]]


## Joules needed to break this bond when it is sound.
func bond_toughness(bond: int) -> float:
	var weaker := minf(
		material_of(blueprint.bond_a[bond]).toughness, material_of(blueprint.bond_b[bond]).toughness
	)
	# A cut through a barrel or a bonnet goes mostly through air.
	var solid := minf(
		blueprint.fill[blueprint.bond_a[bond]], blueprint.fill[blueprint.bond_b[bond]]
	)
	return (
		weaker * blueprint.bond_area[bond] * blueprint.bond_joint[bond] * clampf(solid, HOLLOW, 1.0)
	)


## The section of a shard where it stands in the ground, about.
func root_area(shard: int) -> float:
	return blueprint.volume[shard] / (2.0 * blueprint.radius[shard])


## Joules needed to knock a sound shard out of the ground.
func root_toughness(shard: int) -> float:
	var hold := LEFT_STANDING if blueprint.loose else DUG_IN
	return material_of(shard).toughness * root_area(shard) * hold


func _make_graph() -> void:
	graph.mass = blueprint.masses()
	for shard in blueprint.shard_count:
		total_mass += graph.mass[shard]
		middle += center[shard] * graph.mass[shard]
	middle /= total_mass
	if blueprint.pattern == null:
		_calculate_strength()
	graph = blueprint.pattern.copy_for(center, bond_middle, graph.mass)


## Once per kind of building: how much every joint carries, so that the untouched one stands.
func _calculate_strength() -> void:
	var pattern := SupportGraph.new()
	pattern.mass = graph.mass
	pattern.anchored = blueprint.anchored
	pattern.frame = blueprint.frame
	pattern.center = center
	pattern.bond_middle = bond_middle
	pattern.bond_a = blueprint.bond_a
	pattern.bond_b = blueprint.bond_b
	var bonds := blueprint.bond_a.size()
	var rest_on_b := PackedFloat32Array()
	var rest_on_a := PackedFloat32Array()
	var cost_on_b := PackedInt32Array()
	var cost_on_a := PackedInt32Array()
	for bond in bonds:
		pattern.bond_width.append(sqrt(blueprint.bond_area[bond]))
		var a := blueprint.bond_a[bond]
		var b := blueprint.bond_b[bond]
		var down := (center[a] - center[b]).normalized().y  # 1 when a stands right on b
		var m1 := material_of(a)
		var m2 := material_of(b)
		var compression := minf(m1.compression, m2.compression)
		var shear := minf(m1.shear, m2.shear) * blueprint.bond_joint[bond]
		var tension := minf(m1.tension, m2.tension) * blueprint.bond_joint[bond]
		# kPa * m² = kN; the graph works in kilograms.
		var to_kilograms := blueprint.bond_area[bond] * 1000.0 / GRAVITY
		rest_on_b.append(_capacity(down, compression, shear, tension) * to_kilograms)
		rest_on_a.append(_capacity(-down, compression, shear, tension) * to_kilograms)
		# A loosely fitted frame is a poor support even when it stands right below.
		var fit := blueprint.bond_joint[bond]
		var span := center[a].distance_to(center[b]) / (fit * fit)
		cost_on_b.append(_cost(down, span * m2.softness))
		cost_on_a.append(_cost(-down, span * m1.softness))
	pattern.setup(rest_on_b, rest_on_a, cost_on_b, cost_on_a)
	pattern.reinforce(BUILT_WITH)
	pattern.restore()
	blueprint.pattern = pattern


func _capacity(down: float, compression: float, shear: float, tension: float) -> float:
	return lerpf(shear, compression, down) if down > 0.0 else lerpf(shear, tension, -down)


## What a metre of the way to the ground costs. In a frame the weight goes down the next column and
## does not wander along the slabs to the core: with the columns gone, what they carried comes down.
func _cost(down: float, span: float) -> int:
	if blueprint.frame and down > 0.0:
		return ceili(span * 10.0 * lerpf(2.6, FRAME_DOWN, smoothstep(0.0, 0.6, down)))
	return ceili(span * 10.0 * (lerpf(2.6, 1.0, down) if down > 0.0 else lerpf(2.6, 5.0, -down)))


func _make_bodies() -> void:
	for shard in blueprint.shard_count:
		var body := PhysicsServer3D.body_create()
		PhysicsServer3D.body_set_mode(body, PhysicsServer3D.BODY_MODE_STATIC)
		PhysicsServer3D.body_add_shape(body, shapes[shard])
		PhysicsServer3D.body_set_collision_layer(body, LAYER)
		PhysicsServer3D.body_set_collision_mask(body, 0)
		var at := Transform3D(place.basis, center[shard])
		PhysicsServer3D.body_set_state(body, PhysicsServer3D.BODY_STATE_TRANSFORM, at)
		PhysicsServer3D.body_set_param(
			body, PhysicsServer3D.BODY_PARAM_FRICTION, material_of(shard).friction
		)
		PhysicsServer3D.body_set_space(body, _space)
		bodies.append(body)


## The shard nearest to a point, to hang something on it; see Demolition.ride.
func ride_nearest(point: Vector3) -> Dictionary:
	var nearest := 0
	for shard in center.size():
		if center[shard].distance_squared_to(point) < center[nearest].distance_squared_to(point):
			nearest = shard
	return {"structure": self, "shard": nearest, "point": point}


## Energy it takes to tear a shard out of everything that holds it.
func grip_of(shard: int) -> float:
	var grip := root_toughness(shard) * graph.root_health[shard]
	for link in range(graph.first[shard], graph.first[shard + 1]):
		var bond := graph.link_bonds[link]
		grip += bond_toughness(bond) * graph.bond_health[bond]
	return grip
