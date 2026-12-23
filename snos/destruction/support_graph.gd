class_name SupportGraph
extends RefCounted
## What holds what in one building: elements joined by bonds, some elements anchored to the ground.
## Pure data in packed arrays, no nodes, so it can run on a worker thread.

var mass := PackedFloat32Array()
var anchored := PackedByteArray()
var alive := PackedByteArray()
var bond_a := PackedInt32Array()
var bond_b := PackedInt32Array()
var bond_capacity := PackedFloat32Array()
var bond_alive := PackedByteArray()
## Load carried by each bond after solve(), in the units of mass.
var bond_load := PackedFloat32Array()
## Groups of elements that lost the ground, filled by solve().
var islands: Array[PackedInt32Array] = []

# Neighbours of element i sit in _links[_first[i]] … _links[_first[i + 1] - 1].
var _first := PackedInt32Array()
var _links := PackedInt32Array()
var _link_bonds := PackedInt32Array()


func add_element(element_mass: float, is_anchored: bool) -> int:
	mass.append(element_mass)
	anchored.append(1 if is_anchored else 0)
	alive.append(1)
	return mass.size() - 1


func add_bond(a: int, b: int, capacity: float) -> int:
	bond_a.append(a)
	bond_b.append(b)
	bond_capacity.append(capacity)
	bond_alive.append(1)
	return bond_a.size() - 1


## Call once after all elements and bonds are added.
func build() -> void:
	var count := mass.size()
	bond_load.resize(bond_a.size())
	_first.resize(count + 1)
	_first.fill(0)
	for bond in bond_a.size():
		_first[bond_a[bond] + 1] += 1
		_first[bond_b[bond] + 1] += 1
	for i in count:
		_first[i + 1] += _first[i]
	_links.resize(bond_a.size() * 2)
	_link_bonds.resize(bond_a.size() * 2)
	var cursor := _first.duplicate()
	for bond in bond_a.size():
		var a := bond_a[bond]
		var b := bond_b[bond]
		_links[cursor[a]] = b
		_link_bonds[cursor[a]] = bond
		cursor[a] += 1
		_links[cursor[b]] = a
		_link_bonds[cursor[b]] = bond
		cursor[b] += 1


## Finds what lost the ground and passes the weight of the rest down to it.
## Every element leans on neighbours one step closer to the ground, stronger bonds take more.
func solve() -> void:
	var count := mass.size()
	var steps := PackedInt32Array()
	steps.resize(count)
	steps.fill(-1)
	var order := PackedInt32Array()
	for i in count:
		if anchored[i] and alive[i]:
			steps[i] = 0
			order.append(i)
	_spread(order, steps)

	islands.clear()
	bond_load.fill(0.0)
	var carried := mass.duplicate()
	for at in range(order.size() - 1, -1, -1):
		var element := order[at]
		var step := steps[element]
		if step == 0:
			break
		var strength := 0.0
		for link in range(_first[element], _first[element + 1]):
			var bond := _link_bonds[link]
			if bond_alive[bond] and steps[_links[link]] == step - 1:
				strength += bond_capacity[bond]
		var share := carried[element] / strength
		for link in range(_first[element], _first[element + 1]):
			var bond := _link_bonds[link]
			if bond_alive[bond] and steps[_links[link]] == step - 1:
				var part := share * bond_capacity[bond]
				bond_load[bond] = part
				carried[_links[link]] += part

	for i in count:
		if alive[i] and steps[i] < 0:
			var island := PackedInt32Array([i])
			steps[i] = 0
			_spread(island, steps)
			islands.append(island)


func _spread(order: PackedInt32Array, steps: PackedInt32Array) -> void:
	var at := 0
	while at < order.size():
		var element := order[at]
		at += 1
		for link in range(_first[element], _first[element + 1]):
			var other := _links[link]
			if steps[other] < 0 and alive[other] and bond_alive[_link_bonds[link]]:
				steps[other] = steps[element] + 1
				order.append(other)
