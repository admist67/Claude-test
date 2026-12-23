class_name ShardCanvas
extends Node3D
## Draws every building and all its debris with a handful of merged meshes. Each vertex knows the
## number of its shard; a state texture says which body the shard flies with (or that it is hidden),
## a slot texture holds where that body is. Nothing is cut or rebuilt while playing.

const STATE_SIDE := 128
const SLOTS := 2048
const SLOTS_PER_ROW := 32
const HIDDEN := -1.0
## Slot 0 never moves: everything that still stands uses it.
const STILL := 0
## How far from its place debris may lie and still be drawn whenever that place is in view.
const FLIGHT := 16.0
## Rooms are not drawn from farther than this, small things from farther than FAR_SMALL.
const FAR_INSIDE := 34.0
const FAR_SMALL := 85.0
const SMALL := 3.0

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
## `paint` swaps surfaces, so that copies of one house differ: {"paint_blue": "paint_green"}.
func add(structure: Structure, paint: Dictionary) -> void:
	var plan := structure.blueprint
	structure.shard_ident = _used
	structure.element_ident = _used + plan.shard_count
	_ranges.append(Vector3i(_used, plan.shard_count, plan.element_count))
	make_meshes(plan)
	var is_small := plan.box.get_longest_axis_size() < SMALL
	var by_cluster: Dictionary[int, MeshInstance3D] = {}
	for key: Vector2i in plan.meshes:
		var node := MeshInstance3D.new()
		node.mesh = plan.meshes[key]
		node.transform = structure.place
		for i in node.mesh.get_surface_count():
			var surface: String = plan.mesh_surfaces[key][i]
			node.set_surface_override_material(i, _look(paint.get(surface, surface)))
		add_child(node)
		node.set_instance_shader_parameter(&"first_ident", _used)
		if key.y == 0:  # shards fly about, a whole element never leaves its place
			node.custom_aabb = plan.box.grow(FLIGHT)
			node.visible = false
			by_cluster[key.x] = node
		elif key.x == 1:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.visibility_range_end = FAR_INSIDE
		elif is_small:
			node.visibility_range_end = FAR_SMALL
	_shard_meshes.append(by_cluster)
	_used += plan.shard_count + plan.element_count


## Call once after the last add().
func finish() -> void:
	_state.resize(maxi(ceili(_used / float(STATE_SIDE)), 1) * STATE_SIDE * 4)
	restore()
	_state_texture.set_image(_state_image())
	_state_dirty = false


## Far away woods use these meshes too, with materials of their own.
static func make_meshes(plan: Blueprint) -> void:
	if not plan.meshes.is_empty():
		return
	for surface: Dictionary in plan.surfaces:
		# x: inside or not for whole elements, the cluster for shards. y: 1 for whole ones.
		var key := Vector2i(int(surface.cluster), 1 if surface.kind == "whole" else 0)
		if not plan.meshes.has(key):
			plan.meshes[key] = ArrayMesh.new()
			plan.mesh_surfaces[key] = []
		var mesh: ArrayMesh = plan.meshes[key]
		mesh.add_surface_from_arrays(
			Mesh.PRIMITIVE_TRIANGLES,
			plan.surface_arrays(surface.key),
			[],
			{},
			Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT
		)
		plan.mesh_surfaces[key].append(surface.surface)
	plan.drop_source()


func _look(surface: String) -> ShaderMaterial:
	var look := SurfaceLibrary.shard(surface)
	look.set_shader_parameter("state_map", _state_texture)
	look.set_shader_parameter("slot_map", _slot_texture)
	return look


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
