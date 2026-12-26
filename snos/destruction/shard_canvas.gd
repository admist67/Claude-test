class_name ShardCanvas
extends Node3D
## Draws every building and all its debris with a handful of merged meshes. Each vertex knows the
## number of its shard; a state texture says which body the shard flies with (or that it is hidden),
## a slot texture holds where that body was a tick ago and is now, the shader draws it in between.
## Nothing is cut or rebuilt while playing.

const STATE_SIDE := 128
const SLOTS := 2048
const SLOTS_PER_ROW := 32
const HIDDEN := 65535
## Added to the slot of a shard that is only one end of a board, see Structure.trims.
const TRIMMED := 32768
## Numbers per body in the slot texture: three rows of its transform.
const POSE := 12
## The widest a shard bends, metres; stored as a root so that hair cracks do not vanish.
const MOST_BENT := 0.15
const PART := &"slot_part"
const TREMOR := &"tremor"
## Slot 0 never moves: everything that still stands uses it.
const STILL := 0
## How far from its place debris may lie and still be drawn whenever that place is in view: towers
## reach as far as they are high, and what explodes flies farther still.
const FLIGHT := 16.0
const TOPPLE := 1.2
const BLAST := 45.0
## What the second number of a mesh in the blueprint says about it.
const SHARDS := 0
const WHOLE := 1
const INSIDES := 2
const BITS := 3
const BIT_INSIDES := 4
const KINDS := {"shards": SHARDS, "whole": WHOLE, "bits": BITS}
## The insides of broken pieces: the skin throws their shadow well enough without them.
const CORE := "_core"
const RAW: Array[String] = ["rebar", "wood_raw", "wood_end"]
## Rooms are not drawn from farther than this, small things from farther than FAR_SMALL.
const FAR_INSIDE := 34.0
const FAR_SMALL := 85.0
const SMALL := 3.0

# Four bytes per shard: number of its slot (two), how far it bends, how sooty it is.
var _state := PackedByteArray()
var _slots := PackedFloat32Array()
var _slots_before := PackedFloat32Array()
# Four numbers for every slot, used only by those that hold an end of a board.
var _trims := PackedFloat32Array()
var _state_texture: ImageTexture
var _slot_texture: ImageTexture
var _trim_texture: ImageTexture
var _state_dirty := false
var _trims_dirty := false
# Ticks for which the slots must still be sent: a body that stopped needs one more.
var _slots_dirty := 0
var _used := 0
var _free_slots: Array[int] = []
# building number -> cluster -> mesh with that cluster's shards; -1 - cluster has their pieces
var _shard_meshes: Array[Dictionary] = []
# building number -> its meshes of whole elements
var _whole_meshes: Array[Array] = []
# Of every building: its first number, then how many shards, elements and pieces it has.
var _ranges: Array[Vector4i] = []


func _init() -> void:
	_state.resize(STATE_SIDE * 4)
	_slots.resize(SLOTS * POSE)
	_slots_before.resize(SLOTS * POSE)
	_trims.resize(SLOTS * 4)
	_state_texture = ImageTexture.create_from_image(_state_image())
	_slot_texture = ImageTexture.create_from_image(_slot_image())
	_trim_texture = ImageTexture.create_from_image(_trim_image())
	_clear_slots()


## Adds a building's meshes at their place in the world and numbers its shards and elements.
## `paint` swaps surfaces, so that copies of one house differ: {"paint_blue": "paint_green"}.
func add(structure: Structure, paint: Dictionary) -> void:
	var plan := structure.blueprint
	structure.shard_ident = _used
	structure.element_ident = _used + plan.shard_count
	var pieces := plan.bits.shard_count if plan.bits else 0
	_ranges.append(Vector4i(_used, plan.shard_count, plan.element_count, pieces))
	make_meshes(plan)
	var is_small := plan.box.get_longest_axis_size() < SMALL
	var reach := maxf(FLIGHT, plan.box.size.y * TOPPLE)
	if plan.fuel > 0.0:
		reach = maxf(reach, BLAST)
	var by_cluster: Dictionary[int, MeshInstance3D] = {}
	var wholes: Array[MeshInstance3D] = []
	for key: Vector2i in plan.meshes:
		if key.y == INSIDES or key.y == BIT_INSIDES:
			continue
		var node := _node(plan, key, paint)
		node.transform = structure.place
		add_child(node)
		if key.y == WHOLE:
			wholes.append(node)
		if key.y != WHOLE:  # shards fly about, a whole element never leaves its place
			node.custom_aabb = plan.box.grow(reach)
			node.visible = false
			by_cluster[key.x if key.y == SHARDS else -1 - key.x] = node
			var inside := Vector2i(key.x, INSIDES if key.y == SHARDS else BIT_INSIDES)
			if plan.meshes.has(inside):
				var core := _node(plan, inside, paint)
				core.custom_aabb = node.custom_aabb
				core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				node.add_child(core)
		elif key.x == 1:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			node.visibility_range_end = FAR_INSIDE
		elif is_small:
			node.visibility_range_end = FAR_SMALL
	_shard_meshes.append(by_cluster)
	_whole_meshes.append(wholes)
	_used += plan.shard_count + plan.element_count + pieces


func _node(plan: Blueprint, key: Vector2i, paint: Dictionary) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = plan.meshes[key]
	for i in node.mesh.get_surface_count():
		var surface: String = plan.mesh_surfaces[key][i]
		node.set_surface_override_material(i, _look(paint.get(surface, surface)))
	node.set_instance_shader_parameter(&"first_ident", _used)
	return node


## Call once after the last add().
func finish() -> void:
	restore()
	_state_texture.set_image(_state_image())
	_state_dirty = false


## Far away woods use these meshes too, with materials of their own.
static func make_meshes(plan: Blueprint) -> void:
	if not plan.meshes.is_empty():
		return
	var skins := {}
	for surface: Dictionary in plan.surfaces:
		if not _is_raw(surface.surface):
			skins[Vector2i(int(surface.cluster), KINDS[surface.kind])] = true
	for surface: Dictionary in plan.surfaces:
		# x: inside or not for whole elements, the cluster for shards.
		var key := Vector2i(int(surface.cluster), KINDS[surface.kind])
		if key.y != WHOLE and skins.has(key) and _is_raw(surface.surface):
			key.y = INSIDES if key.y == SHARDS else BIT_INSIDES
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


static func _is_raw(surface: String) -> bool:
	return surface.ends_with(CORE) or surface in RAW


func _look(surface: String) -> ShaderMaterial:
	var look := SurfaceLibrary.shard(surface)
	look.set_shader_parameter("state_map", _state_texture)
	look.set_shader_parameter("slot_map", _slot_texture)
	look.set_shader_parameter("trim_map", _trim_texture)
	return look


## All buildings whole again, all debris gone.
func restore() -> void:
	# Here and not in finish(): a scene may be left while it is still being put together.
	_state.resize(maxi(ceili(_used / float(STATE_SIDE)), 1) * STATE_SIDE * 4)
	_state.fill(0)
	for at in _ranges:
		for ident in range(at.x, at.x + at.y):
			_state.encode_u16(ident * 4, HIDDEN)
		var pieces := at.x + at.y + at.z
		for ident in range(pieces, pieces + at.w):
			_state.encode_u16(ident * 4, HIDDEN)
	for meshes in _shard_meshes:
		for cluster: int in meshes:
			(meshes[cluster] as MeshInstance3D).visible = false
	_clear_slots()
	_state_dirty = true


## Replaces a whole element by its shards, which still sit exactly where they were.
func crack_open(structure: Structure, element: int) -> void:
	structure.element_whole[element] = 0
	_state.encode_u16((structure.element_ident + element) * 4, HIDDEN)
	var plan := structure.blueprint
	for shard in range(plan.element_first[element], plan.element_first[element + 1]):
		_state.encode_u16((structure.shard_ident + shard) * 4, STILL)
	(_shard_meshes[structure.index][plan.element_cluster[element]] as MeshInstance3D).visible = true
	_state_dirty = true


## Gets ready to draw the pieces of a broken shard instead of it, as sooty as it was.
func break_up(structure: Structure, shard: int, from: int, to: int) -> void:
	hide_shard(structure, shard)
	_show_pieces(structure, shard, from, to)


## The same for the halves of split wood, that have put away the shards themselves.
func split_up(structure: Structure, run: PackedInt32Array) -> void:
	var parts := structure.blueprint.parts_first
	for shard in run:
		_show_pieces(structure, shard, parts[shard], parts[shard + 1])


func _show_pieces(structure: Structure, shard: int, from: int, to: int) -> void:
	if from == to:
		return
	var plan := structure.blueprint
	var pieces := structure.pieces()
	for piece in range(from, to):
		_state[(pieces.shard_ident + piece) * 4 + 3] = _state[
			(structure.shard_ident + shard) * 4 + 3
		]
	var cluster := plan.element_cluster[plan.element[shard]]
	(_shard_meshes[structure.index][-1 - cluster] as MeshInstance3D).visible = true


## A broken element's own mesh is of no more use: it may show one end of a board that was cut, as
## sooty as the shard was. Returns its number, or -1 if it shows one already.
func spare(structure: Structure, shard: int) -> int:
	var ident := structure.element_ident + structure.blueprint.element[shard]
	if structure.idents or _state.decode_u16(ident * 4) != HIDDEN:
		return -1
	_state[ident * 4 + 3] = _state[_ident(structure, shard) * 4 + 3]
	for node: MeshInstance3D in _whole_meshes[structure.index]:
		node.custom_aabb = structure.blueprint.box.grow(FLIGHT)
	return ident


func move_shard(structure: Structure, shard: int, slot: int) -> void:
	if structure.trims:
		var trim := structure.trims[shard]
		for i in 4:
			_trims[slot * 4 + i] = trim[i]
		_trims_dirty = true
		slot += TRIMMED
	_state.encode_u16(_ident(structure, shard) * 4, slot)
	_state_dirty = true


func hide_shard(structure: Structure, shard: int) -> void:
	_state.encode_u16(_ident(structure, shard) * 4, HIDDEN)
	_state_dirty = true


## Opens cracks around a shard, or buckles it if it is metal.
func bend(structure: Structure, shard: int, amount: float) -> void:
	var at := _ident(structure, shard) * 4 + 2
	_state[at] = maxi(_state[at], ceili(sqrt(minf(amount / MOST_BENT, 1.0)) * 255.0))
	_state_dirty = true


func soot(structure: Structure, shard: int, amount: float) -> void:
	var at := _ident(structure, shard) * 4 + 3
	_state[at] = mini(_state[at] + roundi(amount * 255.0), 255)
	_state_dirty = true


func take_slot() -> int:
	return -1 if _free_slots.is_empty() else _free_slots.pop_back()


func give_slot(slot: int) -> void:
	_free_slots.append(slot)


func free_slot_count() -> int:
	return _free_slots.size()


## Where the body is after this tick.
func place_slot(slot: int, basis: Basis, offset: Vector3) -> void:
	var at := slot * POSE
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
	_slots_dirty = 2


## A body that has just appeared: a tick ago it was where it stood, or a part of the body in `from`.
func put_slot(slot: int, basis: Basis, offset: Vector3, from := STILL) -> void:
	place_slot(slot, basis, offset)
	for i in POSE:
		_slots_before[slot * POSE + i] = _slots_before[from * POSE + i]


## Call once per tick, after the bodies have been placed.
func flush() -> void:
	if _trims_dirty:
		_trim_texture.update(_trim_image())
		_trims_dirty = false
	if _state_dirty:
		_state_texture.update(_state_image())
		_state_dirty = false
	if _slots_dirty > 0:
		_slot_texture.update(_slot_image())
		_slots_before = _slots.duplicate()
		_slots_dirty -= 1


## Call every frame: how far the time is between the last two ticks.
func show_part(part: float) -> void:
	RenderingServer.global_shader_parameter_set(PART, part)


## Everything round a point trembles by so many metres until this is called with none.
func tremble(at: Vector3, metres: float) -> void:
	RenderingServer.global_shader_parameter_set(TREMOR, Vector4(at.x, at.y, at.z, metres))


func _ident(structure: Structure, shard: int) -> int:
	return structure.idents[shard] if structure.idents else structure.shard_ident + shard


func _clear_slots() -> void:
	_free_slots.clear()
	for slot in range(SLOTS - 1, 0, -1):
		_free_slots.append(slot)
	place_slot(STILL, Basis.IDENTITY, Vector3.ZERO)
	_slots_before = _slots.duplicate()


func _state_image() -> Image:
	return Image.create_from_data(
		STATE_SIDE, _state.size() / STATE_SIDE / 4, false, Image.FORMAT_RGBA8, _state
	)


func _trim_image() -> Image:
	return Image.create_from_data(
		SLOTS_PER_ROW, SLOTS / SLOTS_PER_ROW, false, Image.FORMAT_RGBAF, _trims.to_byte_array()
	)


func _slot_image() -> Image:
	var both := _slots_before.to_byte_array()
	both.append_array(_slots.to_byte_array())
	return Image.create_from_data(
		SLOTS_PER_ROW * 3, SLOTS / SLOTS_PER_ROW * 2, false, Image.FORMAT_RGBAF, both
	)
