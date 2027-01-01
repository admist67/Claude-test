class_name Creaks
extends RefCounted
## Joints that carry more than they can: they creak, then give way. A collapse starts at the wound
## and runs away from it.

const PER_TICK := 16
## An answer that takes longer than so many seconds is late.
const IN_TIME := 0.055
## So many more calculations have to find a joint overloaded before it gives way: until then the
## weight may still find its way round it.
const CONFIRMED := 3
## The same in a building that several explosions have shaken loose: it is to come down, and soon.
const CONFIRMED_LOOSE := 1
## A building is at rest only when so many calculations in a row found nothing overloaded: round a
## wide hole the load jumps from joint to joint, and one of them may miss it.
const SETTLED := 6
## Joints that show cracks and trickle dust when a building starts to give way.
const WARNING_SIGNS := 6
const BURST_SPEED := 1.8
## Metres by which the edge of a collapse is ragged. What is farther from the wound waits until all
## that is nearer has given way or found its hold: a roof does not go before the wall under it.
const RAGGED := 1.0
## Within so many seconds after a joint gave way the next ones do not creak for long: at most so
## many seconds, and hardly at all with several times the load they can carry.
const RUNNING := 1.2
const RUNNING_WAIT := 0.12
## With this share of the bodies that may move at once in the air a collapse runs on no faster than
## with so many seconds between two joints: the phone has enough to do.
const CROWD := 0.8
const CROWDED_WAIT := 0.3
## Beyond this share no joint that is still held up from below lets go before some of the bodies
## have come to rest, but it holds no longer than so many seconds past its time.
const JAMMED := 1.2
const JAM_HOLDS := 0.4
const HOPELESS := 3.0
## What has nothing under it any more does not hang in the air for longer than this.
const BARE_WAIT := Vector2(0.05, 0.35)
## No two joints are alike: share of the wait.
const UNEVEN := 0.2

var _site: Demolition
## Numbers of the buildings with overloaded joints.
var _creaking: Dictionary[int, bool] = {}


func _init(site: Demolition) -> void:
	_site = site


func clear() -> void:
	_creaking.clear()


## The answer took so long. A slow phone makes a collapse slower, but it must not run out of breath
## meanwhile.
func excuse(structure: Structure, seconds: float) -> void:
	var late := maxf(seconds - IN_TIME, 0.0)
	structure.blown_at += late
	structure.wounded_at += late
	structure.gave_way_at += late


## Takes the answer of a support calculation: joints that were relieved hold, new ones creak.
func note(structure: Structure, answer: SupportGraph) -> void:
	var overloaded := answer.overloaded
	var away := answer.away
	var edge := INF
	for bond in overloaded:
		edge = minf(edge, away.get(bond, 0.0))
	edge += RAGGED
	structure.settling = structure.settling - 1 if overloaded.is_empty() else SETTLED
	structure.bare = answer.bare
	for bond: int in structure.failing.keys():
		if not overloaded.has(bond) or away.get(bond, 0.0) > edge:
			structure.failing.erase(bond)
			structure.doubts.erase(bond)
		elif structure.doubts.get(bond, 0) > 1:
			structure.doubts[bond] -= 1
		else:
			structure.doubts.erase(bond)
	var fresh: Array[int] = []
	for bond in overloaded:
		if away.get(bond, 0.0) > edge or structure.failing.has(bond):
			continue
		if structure.graph.bond_health[bond] > 0.0:
			var wait := _wait(structure, bond, overloaded[bond], answer.bare.has(bond))
			structure.failing[bond] = _site.clock() + wait
			structure.doubts[bond] = CONFIRMED_LOOSE if structure.shaken > 0.0 else CONFIRMED
			fresh.append(bond)
	if not fresh.is_empty():
		_creaking[structure.index] = true
		_warn(structure, fresh)


## Seconds until a joint with this many times its load gives way.
func _wait(structure: Structure, bond: int, strain: float, bare: bool) -> float:
	var longest := structure.material_of(structure.blueprint.bond_a[bond]).warning
	if _site.clock() - structure.gave_way_at < RUNNING:
		var crowd := 0.0 if bare else minf(_site.crowd() / CROWD, 1.0)
		var wait := lerpf(RUNNING_WAIT, CROWDED_WAIT, crowd)
		longest = Vector2(wait * crowd * 0.5, minf(longest.y, wait))
	if bare:
		longest = longest.min(BARE_WAIT)
	var hopeless := clampf((strain - 1.0) / (HOPELESS - 1.0), 0.0, 1.0)
	var seconds := lerpf(longest.y, longest.x, sqrt(hopeless)) * Tuning.value("warning")
	return seconds * randf_range(1.0 - UNEVEN, 1.0 + UNEVEN)


func _warn(structure: Structure, fresh: Array[int]) -> void:
	fresh.sort_custom(
		func(a: int, b: int) -> bool: return structure.failing[a] < structure.failing[b]
	)
	for n in mini(WARNING_SIGNS, fresh.size()):
		var bond := fresh[n]
		var material := structure.material_of(structure.blueprint.bond_a[bond])
		_site.show_damage(structure, bond, 0.6)
		_site.fx.strain(material, structure.bond_middle[bond], n == 0)


func tick() -> void:
	var now := _site.clock()
	var left := PER_TICK
	var held := JAM_HOLDS if _site.crowd() > JAMMED else 0.0
	for index: int in _creaking.keys():
		var structure := _site.structures[index]
		if structure.failing.is_empty():
			_creaking.erase(index)
			continue
		for bond: int in structure.failing.keys():
			var due := structure.failing[bond]
			if (
				structure.doubts.has(bond)
				or now < due
				or (now < due + held and not structure.bare.has(bond))
			):
				continue
			left -= 1
			if left < 0:
				return
			structure.failing.erase(bond)
			if structure.graph.bond_health[bond] > 0.0:
				_give_way(structure, bond)


func _give_way(structure: Structure, bond: int) -> void:
	structure.graph.bond_health[bond] = 0.0
	structure.needs_solve = true
	structure.gave_way_at = _site.clock()
	_site.show_damage(structure, bond, 1.0)
	var material := structure.material_of(structure.blueprint.bond_a[bond])
	_site.fx.give_way(material, structure.bond_middle[bond], structure.blueprint.bond_area[bond])
	if material.bursts:
		_burst(structure, bond)


## The weaker of two shards pressed together is squeezed out of the wall.
func _burst(structure: Structure, bond: int) -> void:
	var graph := structure.graph
	var a := structure.blueprint.bond_a[bond]
	var b := structure.blueprint.bond_b[bond]
	var between := structure.center[a] - structure.center[b]
	if absf(between.normalized().y) < 0.5:
		return
	var weaker := a if graph.mass[a] < graph.mass[b] else b
	if not graph.standing[weaker] or graph.root_health[weaker] > 0.0 or structure.is_back(bond):
		return
	for link in range(graph.first[weaker], graph.first[weaker + 1]):
		graph.bond_health[graph.link_bonds[link]] = 0.0
	_site.show_damage(structure, bond, 1.0)
	var out := structure.bond_middle[bond] - structure.middle
	out.y = 0.0
	structure.kicks[weaker] = out.normalized() * BURST_SPEED * randf_range(0.6, 1.4)
