class_name SurfaceLibrary
extends RefCounted
## Looks of all solids by the name their models use.

const SPECIAL: Array[String] = [
	"ground", "leaves", "grass", "glass", "wire", "ceramic", "plant", "flash"
]
const TEXTURES := "res://materials/textures/"
## name -> texture set, tint, saturation, extra shader parameters.
const SURFACES := {
	"brick": ["brick", Color(0.92, 0.88, 0.85), 0.85, {}],
	"brick_core": ["brick_core", Color(0.95, 0.9, 0.86), 0.9, {}],
	"plaster": ["plaster", Color(0.86, 0.88, 0.80), 0.9, {}],
	"plaster_white": ["plaster", Color(1.0, 1.02, 1.02), 0.55, {"uv_scale": 0.8}],
	"plaster_pink": ["plaster", Color(0.98, 0.80, 0.70), 1.0, {}],
	"wallpaper": ["wallpaper", Color(0.88, 0.92, 0.80), 0.9, {"splash": 0.0}],
	"wallpaper_blue": ["wallpaper", Color(0.74, 0.86, 0.95), 0.8, {"splash": 0.0}],
	"brick_white": ["brick", Color(1.75, 1.72, 1.65), 0.22, {}],
	"concrete": ["concrete", Color(0.95, 0.94, 0.9), 1.0, {}],
	"concrete_core": ["concrete", Color(1.12, 1.08, 1.0), 0.8, {"bump": 2.6, "uv_scale": 1.6}],
	"log": ["wood_old", Color(1.0, 0.9, 0.78), 1.1, {}],
	"log_dark": ["wood_old", Color(0.62, 0.55, 0.50), 0.8, {}],
	"log_red": ["wood_old", Color(0.98, 0.62, 0.44), 1.2, {}],
	"wood_old": ["wood_old", Color(0.85, 0.80, 0.74), 0.8, {}],
	"fence": ["wood_old", Color(1.05, 1.02, 0.98), 0.6, {}],
	"wood_raw": ["wood_raw", Color(1, 1, 1), 0.95, {"splash": 0.0, "bump": 1.6}],
	"wood_end": ["wood_end", Color(1.1, 1.05, 1.0), 0.9, {}],
	"wood_fresh_end": ["wood_end", Color(1.5, 1.35, 1.1), 1.0, {}],
	"bark": ["bark", Color(1.1, 1.05, 1.0), 0.9, {}],
	"paint_white": ["paint", Color(0.92, 0.90, 0.84), 1.0, {}],
	"paint_blue": ["paint", Color(0.36, 0.56, 0.68), 1.0, {}],
	"paint_green": ["paint", Color(0.34, 0.47, 0.31), 1.0, {}],
	"paint_red": ["paint", Color(0.55, 0.22, 0.16), 1.0, {}],
	"paint_yellow": ["paint", Color(0.86, 0.66, 0.30), 1.0, {}],
	"floor": ["paint", Color(0.66, 0.38, 0.22), 1.0, {"splash": 0.0}],
	"paint_grey": ["paint", Color(0.50, 0.53, 0.54), 1.0, {}],
	"paint_brown": ["paint", Color(0.42, 0.29, 0.20), 1.0, {}],
	"slate": ["slate", Color(1.0, 0.98, 0.95), 0.9, {}],
	"slate_core": ["concrete", Color(1.15, 1.13, 1.1), 0.5, {"splash": 0.0}],
	"rust": ["rust", Color(1, 1, 1), 0.85, {"metal": 0.12}],
	"rebar": ["rust", Color(0.55, 0.42, 0.36), 1.0, {}],
	"zinc": ["concrete", Color(0.9, 0.95, 1.0), 0.5, {"metal": 0.1}],
	"cloth_blue": ["concrete", Color(0.34, 0.42, 0.55), 1.0, {}],
	"hay": ["hay", Color(0.95, 0.92, 0.85), 0.9, {}],
	"clay_heap": ["dirt", Color(1.12, 0.80, 0.60), 0.8, {"splash": 0.0, "bump": 1.4}],
	"sand_heap": ["dirt", Color(1.55, 1.30, 0.95), 0.75, {"splash": 0.0, "bump": 0.8}],
	"rubber": ["concrete", Color(0.13, 0.13, 0.13), 0.4, {"bump": 1.6}],
	"steel_dark": ["rust", Color(0.42, 0.42, 0.44), 0.4, {"metal": 0.1}],
	"soil": ["dirt", Color(0.62, 0.50, 0.42), 0.9, {"splash": 0.0, "bump": 1.8}],
	"bark_birch": ["bark_birch", Color(1.0, 0.98, 0.94), 0.8, {}],
	"sign_village": ["sign_village", Color(1, 1, 1), 1.0, {"splash": 0.0}],
	"cloth": ["concrete", Color(0.80, 0.62, 0.55), 1.0, {}],
	# The brickworks: kiln, halls, whatever is laid of bricks.
	"brick_dark": ["brick", Color(0.62, 0.55, 0.52), 0.75, {}],
	"brick_raw": ["brick_set", Color(1.12, 1.0, 0.86), 1.0, {"splash": 0.0}],
	"brick_new": ["brick_set", Color(1.08, 0.60, 0.42), 1.0, {}],
	"clay": ["concrete", Color(0.86, 0.56, 0.40), 0.5, {"splash": 0.0}],
	"tile_white": ["tiles", Color(1.05, 1.08, 1.05), 0.5, {"splash": 0.0}],
	"tile_floor": ["tiles", Color(0.74, 0.50, 0.38), 1.0, {"splash": 0.0}],
	"mosaic_white": ["tiles", Color(1.08, 1.08, 1.02), 0.6, {"uv_scale": 4.0}],
	"mosaic_red": ["tiles", Color(0.80, 0.20, 0.13), 0.8, {"uv_scale": 4.0}],
	"mosaic_gold": ["tiles", Color(0.98, 0.66, 0.22), 0.8, {"uv_scale": 4.0}],
	"mosaic_blue": ["tiles", Color(0.18, 0.40, 0.56), 0.8, {"uv_scale": 4.0}],
	"steel":
	["concrete", Color(0.62, 0.63, 0.66), 0.4, {"splash": 0.0, "uv_scale": 3.0, "cast_metal": 0.8}],
	"bronze":
	["concrete", Color(0.56, 0.38, 0.17), 0.7, {"splash": 0.0, "uv_scale": 1.5, "cast_metal": 1.0}],
	"saw_orange":
	["concrete", Color(0.62, 0.19, 0.035), 0.4, {"splash": 0.0, "uv_scale": 3.0, "enamel": 1.0}],
	"saw_white":
	["concrete", Color(0.60, 0.59, 0.55), 0.4, {"splash": 0.0, "uv_scale": 3.0, "enamel": 0.9}],
	"case_teal":
	["concrete", Color(0.045, 0.28, 0.29), 0.4, {"splash": 0.0, "uv_scale": 3.0, "enamel": 1.0}],
	"case_yellow":
	["concrete", Color(0.60, 0.37, 0.04), 0.4, {"splash": 0.0, "uv_scale": 3.0, "enamel": 0.9}],
	"bar_blue":
	["concrete", Color(0.05, 0.19, 0.46), 0.3, {"splash": 0.0, "uv_scale": 4.0, "enamel": 0.8}],
	"hose_blue":
	["concrete", Color(0.03, 0.24, 0.50), 0.2, {"splash": 0.0, "uv_scale": 8.0, "enamel": 0.5}],
	"case_lime":
	["concrete", Color(0.30, 0.45, 0.02), 0.4, {"splash": 0.0, "uv_scale": 3.0, "enamel": 1.0}],
	"signal_green": ["concrete", Color(0.20, 1.60, 0.40), 0.2, {"splash": 0.0, "enamel": 1.0}],
	"cast_grey":
	["concrete", Color(0.23, 0.23, 0.245), 0.3, {"splash": 0.0, "uv_scale": 6.0, "enamel": 0.6}],
	"rubber_grip":
	["concrete", Color(0.055, 0.055, 0.06), 0.3, {"splash": 0.0, "uv_scale": 8.0, "bump": 1.4}],
	"chrome":
	["concrete", Color(0.80, 0.80, 0.83), 0.2, {"splash": 0.0, "uv_scale": 3.0, "cast_metal": 1.0}],
	"dark_steel":
	["concrete", Color(0.24, 0.24, 0.26), 0.2, {"splash": 0.0, "uv_scale": 4.0, "cast_metal": 0.8}],
	"blade":
	["concrete", Color(0.62, 0.63, 0.66), 0.1, {"splash": 0.0, "uv_scale": 9.0, "cast_metal": 1.0}],
	"cable":
	["concrete", Color(0.42, 0.42, 0.44), 0.2, {"splash": 0.0, "uv_scale": 9.0, "cast_metal": 0.5}],
	"barrel_red":
	["concrete", Color(0.60, 0.05, 0.025), 0.5, {"splash": 0.0, "uv_scale": 2.5, "enamel": 0.9}],
	"goo":
	[
		"paint",
		Color(0.40, 0.58, 0.05),
		0.3,
		{"splash": 0.0, "uv_scale": 0.2, "bump": 0.3, "enamel": 1.0}
	],
	"cord":
	["concrete", Color(0.52, 0.40, 0.24), 1.4, {"splash": 0.0, "uv_scale": 9.0, "bump": 1.8}],
	"olive": ["paint", Color(0.30, 0.34, 0.19), 1.0, {"splash": 0.0, "uv_scale": 1.5}],
	# The brickworks: concrete, steel, machines.
	"panel": ["concrete", Color(1.06, 1.03, 0.95), 0.8, {}],
	"panel_ochre": ["concrete", Color(1.02, 0.78, 0.60), 0.8, {}],
	"wall_white": ["concrete", Color(1.28, 1.27, 1.22), 0.35, {"splash": 0.0}],
	"plaster_green": ["plaster", Color(0.62, 0.78, 0.66), 1.0, {"splash": 0.0}],
	"bitumen": ["concrete", Color(0.20, 0.20, 0.21), 0.5, {"bump": 1.5}],
	"crane_yellow": ["paint", Color(0.88, 0.58, 0.12), 1.0, {}],
	"machine_green": ["paint", Color(0.26, 0.38, 0.30), 1.0, {}],
	"iron":
	["concrete", Color(0.17, 0.17, 0.19), 0.5, {"splash": 0.0, "uv_scale": 2.0, "metal": 0.1}],
	"dynamite": ["concrete", Color(0.85, 0.14, 0.09), 1.0, {"splash": 0.0, "uv_scale": 2.0}],
	"wire": ["concrete", Color(0.12, 0.12, 0.12), 0.5, {"splash": 0.0}],
	# The brickworks: yard things.
	"fuel_red": ["paint", Color(0.70, 0.13, 0.07), 1.15, {}],
	"container_blue": ["paint", Color(0.10, 0.25, 0.46), 1.0, {}],
	"container_red": ["paint", Color(0.40, 0.17, 0.12), 0.9, {}],
	"oxide": ["paint", Color(0.30, 0.165, 0.125), 0.9, {}],
	"cab_blue": ["paint", Color(0.27, 0.42, 0.47), 0.9, {}],
	"lens": ["concrete", Color(0.95, 0.90, 0.75), 0.4, {"splash": 0.0, "uv_scale": 3.0}],
	"ballast": ["dirt", Color(0.80, 0.78, 0.76), 0.25, {"splash": 0.0, "bump": 2.2}],
	"sleeper": ["wood_old", Color(0.42, 0.36, 0.32), 0.6, {"splash": 0.0}],
	"rail": ["rust", Color(0.62, 0.50, 0.44), 0.7, {"splash": 0.0, "metal": 0.12}],
	# The building site.
	"net_green": ["net", Color(0.21, 0.56, 0.38), 1.0, {"splash": 0.0}],
	"fence_sheet": ["paint", Color(0.24, 0.36, 0.42), 0.9, {}],
	"hut_blue": ["paint", Color(0.23, 0.40, 0.55), 0.8, {}],
	"hut_orange": ["paint", Color(0.80, 0.34, 0.12), 0.9, {}],
	"truck_white": ["paint", Color(0.86, 0.86, 0.82), 0.8, {}],
	"toilet_blue": ["concrete", Color(0.16, 0.36, 0.56), 0.5, {}],
	"cement_bag": ["concrete", Color(0.86, 0.80, 0.70), 0.6, {"uv_scale": 1.6}],
	"sign_site": ["sign_site", Color(1, 1, 1), 0.9, {"splash": 0.0}],
	"brick_silicate": ["brick_silicate", Color(1.0, 0.98, 0.95), 0.9, {}],
	"block": ["block", Color(0.92, 0.92, 0.90), 0.9, {}],
	"tape": ["concrete", Color(0.10, 0.10, 0.11), 1.0, {"splash": 0.0}],
	# The yard of the brigade: what is written on its boards, and on the trophies and their plates.
	"sign_base": ["sign_base", Color(1, 1, 1), 1.0, {"splash": 0.0}],
	"sign_plates": ["sign_plates", Color(1.04, 1.02, 0.98), 1.0, {"splash": 0.0}],
	"chalk": ["concrete", Color(1.9, 1.88, 1.78), 0.2, {"splash": 0.0, "uv_scale": 3.0}],
	"board_dark": ["paint", Color(0.19, 0.25, 0.23), 0.8, {"splash": 0.0}],
	"bath": ["concrete", Color(1.12, 1.10, 1.02), 0.35, {"splash": 0.15, "uv_scale": 1.5}],
	"valve_blue": ["paint", Color(0.16, 0.30, 0.46), 0.9, {}],
	# The brigade's excavator, before and after.
	"digger_old": ["rust", Color(1.05, 0.74, 0.40), 0.9, {"splash": 0.2}],
	"digger_rust": ["rust", Color(0.50, 0.42, 0.38), 0.7, {"splash": 0.3, "metal": 0.1}],
	"digger_new":
	["concrete", Color(0.70, 0.34, 0.02), 0.6, {"splash": 0.3, "uv_scale": 1.5, "enamel": 0.85}],
	"digger_steel":
	["concrete", Color(0.13, 0.13, 0.14), 0.3, {"splash": 0.0, "uv_scale": 2.0, "enamel": 0.5}],
	"glove":
	["concrete", Color(0.62, 0.42, 0.24), 1.6, {"splash": 0.0, "uv_scale": 4.0, "bump": 1.6}],
	"sleeve": ["concrete", Color(0.22, 0.30, 0.36), 1.4, {"splash": 0.0, "uv_scale": 6.0}],
	# The finds. They shine: whatever begins with this word is drawn by the polished shader.
	"find_brass":
	["concrete", Color(0.80, 0.52, 0.18), 0.4, {"splash": 0.0, "uv_scale": 2.0, "cast_metal": 1.0}],
	"find_gilt":
	["concrete", Color(0.90, 0.62, 0.24), 0.4, {"splash": 0.0, "uv_scale": 2.0, "enamel": 0.8}],
	"find_bronze":
	["concrete", Color(0.23, 0.14, 0.07), 0.6, {"splash": 0.0, "uv_scale": 3.0, "enamel": 0.6}],
	"find_nickel":
	["concrete", Color(0.72, 0.72, 0.74), 0.2, {"splash": 0.0, "uv_scale": 3.0, "cast_metal": 1.0}],
	"find_steel":
	["concrete", Color(0.34, 0.35, 0.37), 0.4, {"splash": 0.0, "uv_scale": 1.5, "cast_metal": 0.7}],
	"find_black": ["concrete", Color(0.022, 0.022, 0.024), 0.3, {"splash": 0.0, "enamel": 1.0}],
	"find_cherry": ["concrete", Color(0.40, 0.030, 0.026), 0.4, {"splash": 0.0, "enamel": 1.0}],
	"find_cream":
	["concrete", Color(0.80, 0.70, 0.50), 0.5, {"splash": 0.0, "bump": 0.4, "enamel": 0.95}],
	"find_porcelain": ["concrete", Color(0.92, 0.90, 0.85), 0.3, {"splash": 0.0, "enamel": 1.0}],
	"find_veneer":
	[
		"wood_raw",
		Color(0.46, 0.235, 0.115),
		0.9,
		{"splash": 0.0, "uv_scale": 2.6, "bump": 0.5, "enamel": 0.42}
	],
	"find_deck":
	[
		"wood_raw",
		Color(0.98, 0.70, 0.38),
		0.9,
		{"splash": 0.0, "uv_scale": 3.0, "bump": 0.4, "enamel": 0.35}
	],
	"find_wood": ["wood_raw", Color(0.60, 0.37, 0.20), 0.9, {"splash": 0.0, "enamel": 0.20}],
	"find_plank": ["wood_old", Color(0.92, 0.78, 0.62), 0.9, {"splash": 0.0}],
	"find_leather":
	["concrete", Color(0.13, 0.065, 0.035), 1.0, {"splash": 0.0, "uv_scale": 5.0, "enamel": 0.45}],
	"find_clay": ["concrete", Color(0.62, 0.25, 0.10), 0.8, {"splash": 0.0, "enamel": 0.75}],
	"find_biscuit": ["concrete", Color(0.90, 0.52, 0.34), 0.6, {"splash": 0.0}],
	"find_bib": ["concrete", Color(0.92, 0.84, 0.70), 0.4, {"splash": 0.0, "enamel": 0.85}],
	"find_nose": ["concrete", Color(0.52, 0.12, 0.09), 0.4, {"splash": 0.0, "enamel": 1.0}],
	"find_eye": ["concrete", Color(0.62, 0.55, 0.07), 0.4, {"splash": 0.0, "enamel": 1.0}],
	"find_paper":
	["concrete", Color(0.95, 0.90, 0.78), 0.4, {"splash": 0.0, "bump": 0.3, "enamel": 0.7}],
	"find_cloth":
	["concrete", Color(0.60, 0.44, 0.26), 0.9, {"splash": 0.0, "uv_scale": 6.0, "bump": 1.6}],
	"find_dial":
	["concrete", Color(1.0, 0.80, 0.46), 0.4, {"splash": 0.0, "bump": 0.2, "enamel": 1.0}],
	"find_soot": ["concrete", Color(0.13, 0.10, 0.08), 0.6, {"splash": 0.0}],
	"find_rust": ["rust", Color(0.58, 0.46, 0.40), 0.8, {"splash": 0.0, "metal": 0.10}],
	"find_brick":
	["concrete", Color(0.66, 0.27, 0.16), 1.0, {"splash": 0.0, "uv_scale": 3.0, "bump": 1.5}],
	"find_brick_dark":
	["concrete", Color(0.46, 0.17, 0.11), 1.0, {"splash": 0.0, "uv_scale": 3.0, "bump": 1.5}],
	"find_brick_pale":
	["concrete", Color(0.82, 0.42, 0.26), 1.0, {"splash": 0.0, "uv_scale": 3.0, "bump": 1.5}],
	"find_glove":
	["concrete", Color(0.78, 0.74, 0.64), 0.9, {"splash": 0.0, "uv_scale": 6.0, "bump": 1.6}],
	"find_boat_blue": ["paint", Color(0.13, 0.36, 0.50), 1.0, {"splash": 0.0, "enamel": 0.15}],
	"find_boat_white": ["paint", Color(0.92, 0.90, 0.82), 1.0, {"splash": 0.0, "enamel": 0.15}],
}
const POLISHED := "find_"

static var _solids: Dictionary[String, Material] = {}
static var _held: Dictionary[String, ShaderMaterial] = {}
static var _shards: Dictionary[String, ShaderMaterial] = {}


static func solid(surface: String) -> Material:
	if not _solids.has(surface):
		_solids[surface] = _special(surface)
		if _solids[surface] == null:
			var look := "polished" if surface.begins_with(POLISHED) else "surface"
			_solids[surface] = _make(surface, load("res://materials/%s.gdshader" % look))
	return _solids[surface]


static func shard(surface: String) -> ShaderMaterial:
	if not _shards.has(surface):
		if surface == "glass":
			var glass := ShaderMaterial.new()
			glass.shader = load("res://materials/shard_glass.gdshader")
			_shards[surface] = glass
		elif surface == "leaves":
			var leaves := ShaderMaterial.new()
			leaves.shader = load("res://materials/shard_foliage.gdshader")
			leaves.set_shader_parameter("albedo_map", load(TEXTURES + "leaves_a.webp"))
			_shards[surface] = leaves
		else:
			_shards[surface] = _make(surface, load("res://materials/shard.gdshader"))
	return _shards[surface]


static func held(surface: String) -> ShaderMaterial:
	if not _held.has(surface):
		_held[surface] = _make(surface, load("res://materials/held.gdshader"))
	return _held[surface]


## Gives every mesh under the node the look its material names ask for.
static func dress(node: Node, in_hands := false) -> void:
	for mesh_node: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		for i in mesh_node.mesh.get_surface_count():
			var current := mesh_node.mesh.surface_get_material(i)
			if (
				current
				and (SURFACES.has(current.resource_name) or current.resource_name in SPECIAL)
			):
				var surface := current.resource_name
				mesh_node.set_surface_override_material(
					i, held(surface) if in_hands else solid(surface)
				)
		if in_hands:
			mesh_node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Same for a bare mesh, for grass fields. One that is still dressed since the last map is left so.
static func dress_mesh(mesh: Mesh) -> void:
	for i in mesh.get_surface_count():
		var surface := mesh.surface_get_material(i).resource_name
		if surface:
			mesh.surface_set_material(i, solid(surface))


static func set_maps(
	material: ShaderMaterial, texture: String, a: String, n: String, r: String
) -> void:
	material.set_shader_parameter(a, load(TEXTURES + texture + "_a.webp"))
	if ResourceLoader.exists(TEXTURES + texture + "_n.webp"):  # a painted sign has only a picture
		material.set_shader_parameter(n, load(TEXTURES + texture + "_n.webp"))
	else:
		r = ""
	if r:
		material.set_shader_parameter(r, load(TEXTURES + texture + "_r.webp"))


static func _special(surface: String) -> Material:
	match surface:
		"ground":
			var ground := ShaderMaterial.new()
			ground.shader = load("res://materials/ground.gdshader")
			set_maps(ground, "turf", "turf_map", "turf_normal", "")
			set_maps(ground, "dirt", "dirt_map", "dirt_normal", "dirt_orm")
			ground.set_shader_parameter("dirt_soft", load(TEXTURES + "dirt_a.webp"))
			return ground
		"leaves":
			var leaves := ShaderMaterial.new()
			leaves.shader = load("res://materials/foliage.gdshader")
			leaves.set_shader_parameter("albedo_map", load(TEXTURES + "leaves_a.webp"))
			return leaves
		"grass", "plant", "flash":
			var own := ShaderMaterial.new()
			own.shader = load("res://materials/%s.gdshader" % surface)
			return own
		"glass":
			return _plain(Color(0.10, 0.13, 0.14, 0.72), 0.04)
		"wire":
			return _plain(Color(0.03, 0.03, 0.03), 0.7)
		"ceramic":
			return _plain(Color(0.75, 0.74, 0.70), 0.25)
	return null


static func _plain(color: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	if color.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return material


static func _make(surface: String, shader: Shader) -> ShaderMaterial:
	var spec: Array = SURFACES[surface]
	var material := ShaderMaterial.new()
	material.shader = shader
	set_maps(material, spec[0], "albedo_map", "normal_map", "orm_map")
	material.set_shader_parameter("tint", spec[1])
	material.set_shader_parameter("saturation", spec[2])
	for extra: String in spec[3]:
		material.set_shader_parameter(extra, spec[3][extra])
	return material
