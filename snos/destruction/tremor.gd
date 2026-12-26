class_name Tremor
extends RefCounted
## A plate that shakes everything round it. Only joints between things suffer, and the mortar round
## lumps of masonry: the pieces stay big. What is ripe waits a moment and then gives way all at once.

const REACH := 2.2
## The shaking is worked out in portions of so many seconds.
const PORTION := 0.2
## Seconds at full power right under the plate until a joint gives way, by what the weaker side is
## made of; joints that are left out hold. No two are alike: share of that time.
const LASTS := {
	&"glass_break": 0.25,
	&"slate_hit": 0.9,
	&"wood_hit": 1.5,
	&"brick_hit": 1.8,
	&"concrete_hit": 4.2,
	&"metal_hit": 6.0,
}
const UNEVEN := 0.35
## At the edge of its reach the shaking is so much weaker.
const EDGE := 0.35
## Lumps that hold together are about so big, metres: a pane goes to bits.
const LUMPS := {&"glass_break": 0.02, &"brick_hit": 0.8, &"concrete_hit": 1.5}
## So many shards at most are felt at once.
const MOST_SHARDS := 384
## Ripe joints wait so many seconds for others and let go together. Panes and slates do not wait.
const PATIENCE := 0.7
const BRITTLE := 1.2
## A joint that is not ripe yet has this share of its strength left at least.
const LEFT := 0.25
## The plate has moved when it is farther than this from where the joints were counted.
const MOVED := 0.5
## Metres a second with which loose things and shaken out lumps jump.
const HOPS := 0.7
const DANCERS := 8

## How far it has got, 0 … 1: grows while nothing gives way yet.
var tension := 0.0

var _site: Worksite
## Building and joint -> seconds of full shaking it has had.
var _felt: Dictionary[Vector2i, float] = {}
## What is within reach now: building, joint, how strongly it is shaken, how long it lasts.
var _joints: Array[Array] = []
var _at := Vector3.INF
var _owed := 0.0
var _ripe_since := -INF


func _init(site: Worksite) -> void:
	_site = site


func clear() -> void:
	_felt.clear()
	_joints.clear()
	_at = Vector3.INF


## `power` times `seconds` of shaking at a point. Returns how many joints gave way just now.
func shake(hit: Dictionary, power: float, seconds: float) -> int:
	_owed += seconds
	if _owed < PORTION:
		return 0
	var dose := _owed * power
	_owed = 0.0
	if _at.distance_to(hit.position) > MOVED:
		_count_joints(hit.position)
	_dance(hit)
	return _wear(hit, dose)


## All joints round the plate that can work loose.
func _count_joints(point: Vector3) -> void:
	_at = point
	_joints.clear()
	var ball := SphereShape3D.new()
	ball.radius = REACH
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = ball
	query.transform.origin = point
	query.collision_mask = Structure.LAYER
	var space := _site.get_world_3d().direct_space_state
	for part in space.intersect_shape(query, MOST_SHARDS):
		if not _site._shard_of.has(part.rid):
			continue
		var at: Vector2i = _site._shard_of[part.rid]
		var structure := _site.structures[at.x]
		var graph := structure.graph
		var shard := at.y
		for link in range(graph.first[shard], graph.first[shard + 1]):
			var other := graph.links[link]
			var bond := graph.link_bonds[link]
			var away := structure.bond_middle[bond].distance_to(point)
			if shard > other or away > REACH or graph.bond_health[bond] <= 0.0:
				continue
			var lasts := _lasts(structure, bond, shard, other)
			if lasts > 0.0:
				_joints.append([structure, bond, lerpf(1.0, EDGE, away / REACH), lasts])


## Seconds that a joint stands under full power, or nothing if it holds for ever.
func _lasts(structure: Structure, bond: int, a: int, b: int) -> float:
	var plan := structure.blueprint
	var weak := structure.material_of(a).hit_sound
	var other := structure.material_of(b).hit_sound
	if LASTS.get(other, 9.0) < LASTS.get(weak, 9.0):
		weak = other
	var lasts: float = LASTS.get(weak, 0.0)
	if plan.element[a] == plan.element[b]:
		var lump: float = LUMPS.get(weak, 0.0)
		if lump == 0.0 or _lump(structure, a, lump) == _lump(structure, b, lump):
			return 0.0
	var part := fposmod(sin(bond * 12.9898 + structure.index * 78.233) * 43758.5453, 1.0)
	return lasts * lerpf(1.0 - UNEVEN, 1.0 + UNEVEN, part)


func _lump(structure: Structure, shard: int, size: float) -> Vector3i:
	var at := structure.blueprint.center[shard] / size
	at.x += 0.5 * (floori(at.y) & 1)  # as bricks are laid
	return Vector3i(at.floor())


func _wear(hit: Dictionary, dose: float) -> int:
	var ripe: Array[Array] = []
	var brittle: Array[Array] = []
	var most := 0.0
	var shown := randi() % maxi(_joints.size(), 1)
	for i in _joints.size():
		var joint := _joints[i]
		var structure: Structure = joint[0]
		var bond: int = joint[1]
		var health := structure.graph.bond_health[bond]
		if health <= 0.0:
			continue
		var key := Vector2i(structure.index, bond)
		var part: float = _felt.get(key, 0.0) + dose * joint[2] / joint[3]
		_felt[key] = part
		if joint[3] < BRITTLE:
			if part >= 1.0:
				brittle.append(joint)
			continue
		most = maxf(most, part)
		if part >= 1.0:
			ripe.append(joint)
		structure.graph.bond_health[bond] = minf(health, lerpf(1.0, LEFT, minf(part, 1.0)))
		if i == shown or part > 0.6 and randf() < 0.04:
			_site.show_damage(structure, bond, part * 0.6)
			var material := structure.material_of(structure.graph.bond_a[bond])
			_site.fx.strain(material, structure.bond_middle[bond], randf() < 0.3)
	tension = minf(most, 1.0)
	if ripe.is_empty():
		_ripe_since = _site.clock()
	elif _site.clock() - _ripe_since >= PATIENCE:
		brittle.append_array(ripe)
		_ripe_since = _site.clock()
	if not brittle.is_empty():
		_let_go(brittle, hit)
	return brittle.size()


func _let_go(ripe: Array[Array], hit: Dictionary) -> void:
	var wounds: Dictionary[Structure, PackedVector3Array] = {}
	var firsts: Dictionary[Structure, int] = {}
	for joint in ripe:
		var structure: Structure = joint[0]
		var bond: int = joint[1]
		structure.graph.bond_health[bond] = 0.0
		_site.show_damage(structure, bond, 1.0)
		var at := structure.bond_middle[bond]
		if not wounds.has(structure):
			wounds[structure] = PackedVector3Array()
			firsts[structure] = bond
		wounds[structure].append(at)
		for shard: int in [structure.graph.bond_a[bond], structure.graph.bond_b[bond]]:
			var out := (
				(at - _at).normalized() * 0.4 + (hit.normal as Vector3) * randf_range(0.3, 1.0)
			)
			structure.kicks[shard] = out * HOPS
	for structure in wounds:
		structure.needs_solve = true
		structure.wound_at(wounds[structure].slice(0, 8), _site.clock())
		structure.hit_at(hit.position, _site.clock())
		var material := structure.material_of(structure.graph.bond_a[firsts[structure]])
		_site.fx.give_way(material, wounds[structure][0], 0.3)
	for i in mini(ripe.size(), 5):
		var joint: Array = ripe[randi() % ripe.size()]
		var structure: Structure = joint[0]
		var material := structure.material_of(structure.graph.bond_a[joint[1]])
		_site.fx.dust(material, structure.bond_middle[joint[1]], hit.normal, 0.8, 2)


## What lies about jumps up and down, and the plate shoves what it is pressed to.
func _dance(hit: Dictionary) -> void:
	_site.strike(hit, hit.way, 90.0, 0.25, 0.5, true)
	var left := DANCERS
	for debris: Debris in _site._debris.values():
		var away := debris.now.origin.distance_to(hit.position)
		if away > REACH or debris.is_nailed():
			continue
		if debris.frozen and _site.crowd() > 0.5:
			continue
		_site.wake(debris)
		var hop := HOPS * (1.0 - away / REACH * 0.6) * minf(1.0, 60.0 / debris.mass)
		var way := Vector3(randfn(0.0, 0.5), 1.0, randfn(0.0, 0.5)) * hop
		PhysicsServer3D.body_apply_central_impulse(debris.body, way * debris.mass)
		left -= 1
		if left == 0:
			return
