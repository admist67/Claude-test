class_name ShardCanvas
extends Node3D
## Draws every building and all its debris with a handful of merged meshes. Each vertex knows the
## number of its shard; a state texture says which body the shard flies with (or that it is hidden),
## a slot texture holds where that body is. Nothing is cut or rebuilt while playing.

const STATE_SIDE := 128
const SLOTS := 1024
const SLOTS_PER_ROW := 32
const HIDDEN := -1.0
## Slot 0 never moves: everything that still stands uses it.
const STILL := 0
const WORLD := AABB(Vector3(-200, -20, -200), Vector3(400, 120, 400))

var _state := PackedFloat32Array()
var _slots := PackedFloat32Array()
var _state_texture: ImageTexture
var _slot_texture: ImageTexture
var _state_dirty := false
var _slots_dirty := false
var _used := 0
var _free_slots: Array[int] = []
# building number -> cluster -> mesh with that cluster's shards
var _shard_meshes: Array[Dictionary] = []
var _ranges: Array[Vector3i] = []


func _init() -> void:
	_state.resize(STATE_SIDE * 4)
	_slots.resize(SLOTS * 12)
	_state_texture = ImageTexture.create_from_image(_state_image())
	_slot_texture = ImageTexture.create_from_image(_slot_image())
	_clear_slots()


## Adds a building's meshes at their place in the world and numbers its shards and elements.
func add(structure: Structure, place: Transform3D) -> void:
	var plan := structure.blueprint
	structure.shard_ident = _used
	structure.element_ident = _used + plan.shard_count
	_ranges.append(Vector3i(_used, plan.shard_count, plan.element_count))
	var meshes: Dictionary[Vector2i, ArrayMesh] = {}
	for surface: Dictionary in plan.surfaces:
		var is_whole: bool = surface.kind == "whole"
		var key := Vector2i(int(surface.cluster), 1 if is_whole else 0)
		if not meshes.has(key):
			meshes[key] = ArrayMesh.new()
		var arrays := plan.surface_arrays(surface.key, _used)
		arrays[Mesh.ARRAY_VERTEX] = place * (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array)
		var turn := Transform3D(place.basis, Vector3.ZERO)
		arrays[Mesh.ARRAY_NORMAL] = turn * (arrays[Mesh.ARRAY_NORMAL] as PackedVector3Array)
		arrays[Mesh.ARRAY_TANGENT] = _turned(arrays[Mesh.ARRAY_TANGENT], place.basis, 0)
		arrays[Mesh.ARRAY_CUSTOM0] = _turned(arrays[Mesh.ARRAY_CUSTOM0], place.basis, 1)
		var mesh := meshes[key]
		mesh.add_surface_from_arrays(
			Mesh.PRIMITIVE_TRIANGLES,
			arrays,
			[],
			{},
			Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
		)
		var look := SurfaceLibrary.shard(surface.surface)
		look.set_shader_parameter("state_map", _state_texture)
		look.set_shader_parameter("slot_map", _slot_texture)
		mesh.surface_set_material(mesh.get_surface_count() - 1, look)
	var by_cluster: Dictionary[int, MeshInstance3D] = {}
	for key in meshes:
		var node := MeshInstance3D.new()
		node.mesh = meshes[key]
		if key.y == 0:  # shards fly anywhere, a whole element never leaves its place
			node.custom_aabb = WORLD
		node.visible = key.y == 1
		add_child(node)
		if key.y == 0:
			by_cluster[key.x] = node
	_shard_meshes.append(by_cluster)
	_used += plan.shard_count + plan.element_count
	_state.resize(ceili(_used / float(STATE_SIDE)) * STATE_SIDE * 4)
	restore()
	_state_texture.set_image(_state_image())


## All buildings whole again, all debris gone.
func restore() -> void:
	_state.fill(0.0)
	for at in _ranges:
		for ident in range(at.x, at.x + at.y):
			_state[ident * 4] = HIDDEN
	for meshes in _shard_meshes:
		for cluster: int in meshes:
			(meshes[cluster] as MeshInstance3D).visible = false
	_clear_slots()
	_state_dirty = true


## Replaces a whole element by its shards, which still sit exactly where they were.
func crack_open(structure: Structure, element: int) -> void:
	structure.element_whole[element] = 0
	_state[(structure.element_ident + element) * 4] = HIDDEN
	var plan := structure.blueprint
	for shard in range(plan.element_first[element], plan.element_first[element + 1]):
		_state[(structure.shard_ident + shard) * 4] = STILL
	(_shard_meshes[structure.index][plan.element_cluster[element]] as MeshInstance3D).visible = true
	_state_dirty = true


func move_shard(structure: Structure, shard: int, slot: int) -> void:
	_state[(structure.shard_ident + shard) * 4] = slot
	_state_dirty = true


func hide_shard(structure: Structure, shard: int) -> void:
	_state[(structure.shard_ident + shard) * 4] = HIDDEN
	_state_dirty = true


## Opens cracks around a shard, or buckles it if it is metal.
func bend(structure: Structure, shard: int, amount: float) -> void:
	var at := (structure.shard_ident + shard) * 4 + 1
	_state[at] = maxf(_state[at], amount)
	_state_dirty = true


func soot(structure: Structure, shard: int, amount: float) -> void:
	var at := (structure.shard_ident + shard) * 4 + 2
	_state[at] = minf(_state[at] + amount, 1.0)
	_state_dirty = true


func take_slot() -> int:
	return -1 if _free_slots.is_empty() else _free_slots.pop_back()


func give_slot(slot: int) -> void:
	_free_slots.append(slot)


func free_slot_count() -> int:
	return _free_slots.size()


func place_slot(slot: int, basis: Basis, offset: Vector3) -> void:
	var at := slot * 12
	_slots[at] = basis.x.x
	_slots[at + 1] = basis.y.x
	_slots[at + 2] = basis.z.x
	_slots[at + 3] = offset.x
	_slots[at + 4] = basis.x.y
	_slots[at + 5] = basis.y.y
	_slots[at + 6] = basis.z.y
	_slots[at + 7] = offset.y
	_slots[at + 8] = basis.x.z
	_slots[at + 9] = basis.y.z
	_slots[at + 10] = basis.z.z
	_slots[at + 11] = offset.z
	_slots_dirty = true


func flush() -> void:
	if _state_dirty:
		_state_texture.update(_state_image())
		_state_dirty = false
	if _slots_dirty:
		_slot_texture.update(_slot_image())
		_slots_dirty = false


func _clear_slots() -> void:
	_free_slots.clear()
	for slot in range(SLOTS - 1, 0, -1):
		_free_slots.append(slot)
	place_slot(STILL, Basis.IDENTITY, Vector3.ZERO)


func _state_image() -> Image:
	return Image.create_from_data(
		STATE_SIDE,
		_state.size() / STATE_SIDE / 4,
		false,
		Image.FORMAT_RGBAF,
		_state.to_byte_array()
	)


func _slot_image() -> Image:
	return Image.create_from_data(
		SLOTS_PER_ROW * 3, SLOTS / SLOTS_PER_ROW, false, Image.FORMAT_RGBAF, _slots.to_byte_array()
	)


## Turns the vector stored at `offset` inside every group of four floats.
func _turned(packed: PackedFloat32Array, basis: Basis, offset: int) -> PackedFloat32Array:
	if basis.is_equal_approx(Basis.IDENTITY):
		return packed
	for i in range(offset, packed.size(), 4):
		var v := basis * Vector3(packed[i], packed[i + 1], packed[i + 2])
		packed[i] = v.x
		packed[i + 1] = v.y
		packed[i + 2] = v.z
	return packed
