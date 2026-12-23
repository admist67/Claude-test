class_name Damage
extends RefCounted
## How the energy of one blow spreads over the joints around it.

## A blow goes first into the joints of the shard it lands on.
const STRUCK_SHARE := 5.0
## Below this share of its strength a hurt joint does not show.
const VISIBLE := 0.12


## Weakens and breaks joints near the point, starting from one shard. Returns joint -> how far it
## is gone; 1 is broken. The hold that shard n has in the ground is joint -1 - n.
static func spread(
	structure: Structure, start: int, point: Vector3, energy: float, radius: float, strength: float
) -> Dictionary[int, float]:
	var graph := structure.graph
	var harm: Dictionary[int, float] = {}
	var weights := _weigh(structure, start, point, radius)
	for attempt in 3:  # what was too much for one joint goes on to the others
		var total := 0.0
		for bond in weights:
			total += weights[bond]
		if total <= 0.0 or energy < 1.0:
			break
		var rest := 0.0
		for bond: int in weights.keys():
			var share := energy * weights[bond] / total
			var health := graph.root_health if bond < 0 else graph.bond_health
			var at := -1 - bond if bond < 0 else bond
			var sound := structure.root_toughness(at) if bond < 0 else structure.bond_toughness(at)
			var need := sound * strength * health[at]
			var left := 0.0
			if share >= need:
				rest += share - need
				weights.erase(bond)
				harm[bond] = 1.0
			else:
				left = health[at] * (1.0 - share / need)
				if share > need * VISIBLE:
					harm[bond] = 1.0 - left
			if bond < 0:
				graph.root_health[at] = left
			else:
				graph.bond_health[at] = left
		energy = rest
	return harm


## Joint -> its part of the energy: near and wide joints of the same group take the most.
static func _weigh(
	structure: Structure, start: int, point: Vector3, radius: float
) -> Dictionary[int, float]:
	var graph := structure.graph
	var plan := structure.blueprint
	radius = maxf(radius, structure.center[start].distance_to(point) + 0.05)
	var owner := structure.group[start]
	var seen: Dictionary[int, bool] = {start: true}
	var queue: Array[int] = [start]
	var weights: Dictionary[int, float] = {}
	var at := 0
	while at < queue.size():
		var shard := queue[at]
		at += 1
		if graph.root_health[shard] > 0.0 and owner == 0:
			var foot := structure.center[shard]
			foot.y = 0.0
			var close := maxf(1.0 - foot.distance_to(point) / radius, 0.0)
			var grip := structure.root_area(shard)
			if shard == start:
				weights[-1 - shard] = STRUCK_SHARE * maxf(close, 0.5) * grip
			elif close > 0.0:
				weights[-1 - shard] = close * close * grip
		for link in range(graph.first[shard], graph.first[shard + 1]):
			var bond := graph.link_bonds[link]
			if graph.bond_health[bond] <= 0.0 or weights.has(bond):
				continue
			var near := 1.0 - structure.bond_middle[bond].distance_to(point) / radius
			if shard == start:
				weights[bond] = STRUCK_SHARE * maxf(near, 0.5) * plan.bond_area[bond]
			elif near > 0.0:
				weights[bond] = near * near * plan.bond_area[bond]
			var other := graph.links[link]
			if (
				not seen.has(other)
				and structure.group[other] == owner
				and structure.center[other].distance_to(point) - plan.radius[other] < radius
			):
				seen[other] = true
				queue.append(other)
	return weights
