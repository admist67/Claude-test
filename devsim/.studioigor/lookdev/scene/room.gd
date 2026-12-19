extends Node3D
# Look-dev scene: the hero's rented room, rendered in several candidate styles.

const K := "res://assets/kenney/"
const KK := "res://assets/kaykit/"
const CH := "res://assets/chars/"
const KS := 0.2  # Kenney Furniture Kit 1.0 units -> meters

var style := "lofi"
var out_path := "/tmp/shot.png"
var frames := 10
var ss := 2.0
var toon := true
var P := {}
var mat_cache := {}
var env: Environment
var cam: Camera3D
var frame := "room"     # room | hud | code
var tod := "night"      # night | dusk
var monitor_screen: MeshInstance3D
var f_nun: FontFile
var f_nun9: FontFile
var f_mono: FontFile
var f_monob: FontFile

const DEF_MAP := {
	"wood": "wood", "woodDark": "wood_dark", "metal": "metal", "metalDark": "metal_dark",
	"metalMedium": "metal_med", "carpet": "fabric", "carpetDarker": "fabric_dark",
	"carpetWhite": "fabric_white", "plant": "plant", "lamp": "lamp_shade", "glass": "glass",
	"_defaultMat": "white", "Skin": "skin", "Eyes": "eyes", "Hair": "hair", "Shirt": "shirt", "Pants": "pants",
}
const CLAY_OWNED := ["tech", "tech_key", "laptop", "plant", "pot", "mug", "poster_a", "poster_b", "poster_ink",
	"note1", "note2", "note3", "chair_fabric", "chair_metal", "skin", "eyes", "hair", "shirt", "pants", "bulb", "book1", "book2", "book3", "lamp_shade_on"]

func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--style="): style = a.substr(8)
		elif a.begins_with("--out="): out_path = a.substr(6)
		elif a.begins_with("--frames="): frames = int(a.substr(9))
		elif a.begins_with("--ss="): ss = float(a.substr(5))
		elif a.begins_with("--toon="): toon = a.substr(7) == "1"
		elif a.begins_with("--frame="): frame = a.substr(8)
		elif a.begins_with("--tod="): tod = a.substr(6)
	get_viewport().scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	get_viewport().scaling_3d_scale = ss
	palette()
	build_room()
	build_props()
	build_people()
	lights()
	camera()
	fonts()
	if frame == "hud":
		build_hud()
	elif frame == "code":
		build_code_ui()
	capture()

# ---------------------------------------------------------------- palettes
func palette() -> void:
	match style:
		"lofi":
			P = {
				"wall": Color("b9a8cc"), "wall_back": Color("b9a8cc"), "trim": Color("6b4a3c"), "frame": Color("3a3150"), "white": Color("e6dff0"),
				"ceiling": Color("8f86aa"), "hall": Color("c9a98f"),
				"wood": Color("c48a5c"), "wood_dark": Color("7c4f37"), "desk": Color("b77d52"),
				"metal": Color("a3abc8"), "metal_dark": Color("2c3050"), "metal_med": Color("5d6488"),
				"fabric": Color("4f8f9a"), "fabric_dark": Color("2f5f6e"), "fabric_white": Color("efe6d8"),
				"blanket": Color("d99a45"), "sheet": Color("ece3d6"), "bed_wood": Color("8b5a3c"),
				"rug": Color("b85a48"), "rug2": Color("e3a95a"),
				"plant": Color("5fae78"), "pot": Color("d9704f"), "soil": Color("4a3428"),
				"lamp_shade": Color("ffe2b0"), "glass": Color(0.55, 0.65, 1.0, 0.06), "sill": Color("ddd3e6"),
				"box": Color("e0a45f"), "box_dark": Color("b87c45"),
				"chair_fabric": Color("3b4f7a"), "chair_metal": Color("2c3050"),
				"tech": Color("22253b"), "tech_key": Color("3a3f5e"), "laptop": Color("8d93ad"),
				"mug": Color("f2c14e"), "note1": Color("ffd166"), "note2": Color("ff8fab"), "note3": Color("7be0b5"),
				"poster_a": Color("ff7a59"), "poster_b": Color("ffd166"), "poster_ink": Color("2a2140"),
				"book1": Color("c8553d"), "book2": Color("f0e6d2"), "book3": Color("3f7f8c"), "book4": Color("e3a95a"),
				"skin": Color("e8b596"), "eyes": Color("1a1a2a"), "hair": Color("a9a5b3"), "shirt": Color("7a5a48"), "pants": Color("3f465f"),
				"floor_a": Color("7f5238"), "floor_b": Color("93603f"), "gap": Color("3f271d"),
				"bulb": Color(1.0, 0.72, 0.38),
			}
		"toy":
			P = {
				"wall": Color("fbe6c4"), "wall_back": Color("8fd8c4"), "trim": Color("ffffff"), "frame": Color("ffffff"), "white": Color("ffffff"),
				"ceiling": Color("f4fbf8"), "hall": Color("fde7c4"),
				"wood": Color("f3c48e"), "wood_dark": Color("d9965b"), "desk": Color("ffffff"),
				"metal": Color("ffffff"), "metal_dark": Color("4b4f80"), "metal_med": Color("9aa0d6"),
				"fabric": Color("ff8f7a"), "fabric_dark": Color("e06b5a"), "fabric_white": Color("ffffff"),
				"blanket": Color("ff8a73"), "sheet": Color("ffffff"), "bed_wood": Color("f3c48e"),
				"rug": Color("b9a6ff"), "rug2": Color("ffd36b"),
				"plant": Color("47c977"), "pot": Color("ff9e6b"), "soil": Color("8a5a3c"),
				"lamp_shade": Color("fff1c9"), "glass": Color(0.8, 0.9, 1.0, 0.05), "sill": Color("ffffff"),
				"box": Color("f2b97a"), "box_dark": Color("d99a55"),
				"chair_fabric": Color("5b7cff"), "chair_metal": Color("ffffff"),
				"tech": Color("3d4270"), "tech_key": Color("ffffff"), "laptop": Color("ff6f91"),
				"mug": Color("ffcf4a"), "note1": Color("ffd166"), "note2": Color("ff8fab"), "note3": Color("7be0b5"),
				"poster_a": Color("6d8cff"), "poster_b": Color("ffd36b"), "poster_ink": Color("ffffff"),
				"book1": Color("ff6f61"), "book2": Color("ffd36b"), "book3": Color("6d8cff"), "book4": Color("47c977"),
				"skin": Color("f6c7a6"), "eyes": Color("2a2a3a"), "hair": Color("dcdce6"), "shirt": Color("f29e4c"), "pants": Color("5b6bb0"),
				"floor_a": Color("eaa96c"), "floor_b": Color("f3bb80"), "gap": Color("c98a52"),
				"bulb": Color(1.0, 0.85, 0.55),
			}
		"clay":
			P = {
				"clay": Color("efe9df"), "chair_fabric": Color("2f6fe0"), "chair_metal": Color("2b3a66"),
				"tech": Color("2f6fe0"), "tech_key": Color("2b3a66"), "laptop": Color("e8553a"),
				"plant": Color("4fb86a"), "pot": Color("f0a43a"), "mug": Color("ffcf3f"),
				"note1": Color("ffd166"), "note2": Color("ff8fab"), "note3": Color("7be0b5"),
				"poster_a": Color("ff6b4a"), "poster_b": Color("ffd166"), "poster_ink": Color("2a2140"),
				"book1": Color("e8553a"), "book2": Color("2f6fe0"), "book3": Color("4fb86a"),
				"skin": Color("eab899"), "eyes": Color("1d1d2b"), "hair": Color("bdbbc6"), "shirt": Color("8a6a52"), "pants": Color("4a5272"),
				"bulb": Color(1.0, 0.75, 0.42),
				"glass": Color(1, 1, 1, 0.05),
			}

func col(key: String) -> Color:
	if style == "clay" and not (key in CLAY_OWNED):
		return P["clay"]
	return P.get(key, Color.MAGENTA)

func mat(key: String) -> Material:
	if mat_cache.has(key):
		return mat_cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = col(key)
	match style:
		"lofi":
			m.roughness = 0.5 if toon else 0.85
			m.metallic_specular = 0.15
			if toon:
				m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
				m.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		"toy":
			m.roughness = 0.38
			m.metallic_specular = 0.6
		"clay":
			m.roughness = 1.0
			m.metallic_specular = 0.12
	if key == "glass":
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = P.get("glass", Color(1, 1, 1, 0.05))
		m.roughness = 0.05
		m.metallic_specular = 0.8
		m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	elif key == "lamp_shade" and style == "lofi":
		m.emission_enabled = true
		m.emission = Color("ffb366")
		m.emission_energy_multiplier = 2.2 if frame != "code" else 1.3
	elif key == "bulb":
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = P["bulb"] * (4.0 if style == "lofi" else 1.6)
	mat_cache[key] = m
	return m

# ---------------------------------------------------------------- helpers
func world_aabb(n: Node) -> AABB:
	var bb := AABB()
	var first := true
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var a: AABB = mi.global_transform * mi.mesh.get_aabb()
		bb = a if first else bb.merge(a)
		first = false
	return bb

func remap_mats(n: Node, map: Dictionary) -> void:
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m = mi.mesh.surface_get_material(i)
			var nm: String = m.resource_name if m else "null"
			var key: String = map.get(nm, DEF_MAP.get(nm, "white"))
			if key == "keep":
				continue
			mi.set_surface_override_material(i, mat(key))

func spawn(path: String, pos: Vector3, rot_y := 0.0, s := KS, map := {}, anchor := "bottom", parent: Node = null) -> Node3D:
	var ps: PackedScene = load(path)
	var inst: Node3D = ps.instantiate()
	var holder := Node3D.new()
	(parent if parent else self).add_child(holder)
	holder.add_child(inst)
	var bb := world_aabb(inst)
	var off := Vector3(-(bb.position.x + bb.size.x * 0.5), -bb.position.y, -(bb.position.z + bb.size.z * 0.5))
	if anchor == "center":
		off.y = -(bb.position.y + bb.size.y * 0.5)
	inst.position += off
	holder.scale = Vector3.ONE * s
	holder.rotation_degrees.y = rot_y
	holder.position = pos
	if map.get("__keep_all", false) == false:
		remap_mats(inst, map)
	return holder

func kn(name: String, pos: Vector3, rot_y := 0.0, s := KS, map := {}, parent: Node = null) -> Node3D:
	return spawn(K + name + ".fbx", pos, rot_y, s, map, "bottom", parent)

func box(size: Vector3, pos: Vector3, key: String, rot := Vector3.ZERO, parent: Node = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat(key)
	mi.position = pos
	mi.rotation_degrees = rot
	(parent if parent else self).add_child(mi)
	return mi

func quad(size: Vector2, pos: Vector3, m: Material, rot := Vector3.ZERO, parent: Node = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = size
	mi.mesh = qm
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = rot
	(parent if parent else self).add_child(mi)
	return mi

func shader_mat(path: String, params := {}) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = load(path)
	for k in params:
		sm.set_shader_parameter(k, params[k])
	return sm

func screen_mat(seed: float, cursor := 9.0) -> ShaderMaterial:
	var e := 2.4 if style == "lofi" else (1.15 if style == "toy" else 1.0)
	return shader_mat("res://shaders/screen.gdshader", {"energy": e, "seed": seed, "cursor_row": cursor})

func node_at(pos: Vector3, rot_y := 0.0, parent: Node = null) -> Node3D:
	var n := Node3D.new()
	(parent if parent else self).add_child(n)
	n.position = pos
	n.rotation_degrees.y = rot_y
	return n

# ---------------------------------------------------------------- room shell
func build_room() -> void:
	var wall_map := {"_defaultMat": "wall", "wood": "trim", "metalDark": "frame", "glass": "glass"}
	# back wall (inner face z=-2): window on the left, plain on the right
	window_wall(-2.0, 0.0, -2.05)
	var back_map := wall_map.duplicate()
	back_map["_defaultMat"] = "wall_back"
	kn("wall", Vector3(1, 0, -2.05), 0, KS, back_map)
	# left wall (inner face x=-2)
	kn("wall", Vector3(-2.05, 0, -1), 90, KS, wall_map)
	kn("wall", Vector3(-2.05, 0, 1), 90, KS, wall_map)
	# right wall (inner face x=2): doorway to the hall at z=-1
	kn("wallDoorway", Vector3(2.05, 0, -1), 90, KS, wall_map)
	kn("wall", Vector3(2.05, 0, 1), 90, KS, wall_map)
	# front wall behind the camera
	kn("wall", Vector3(-1, 0, 2.05), 180, KS, wall_map)
	kn("wall", Vector3(1, 0, 2.05), 180, KS, wall_map)
	# floor and ceiling
	var fm := shader_mat("res://shaders/floor.gdshader", {
		"col_a": col("floor_a") if style != "clay" else Color("e6ddcf"),
		"col_b": col("floor_b") if style != "clay" else Color("e9e1d4"),
		"gap_col": col("gap") if style != "clay" else P["clay"].darkened(0.07),
		"rough": 0.7 if style != "toy" else 0.45, "spec": 0.25 if style != "toy" else 0.5})
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(6.0, 4.4)
	fl.mesh = pm
	fl.material_override = fm
	fl.position = Vector3(0.8, 0, 0)
	add_child(fl)
	box(Vector3(4.4, 0.05, 4.4), Vector3(0, 2.6, 0), "ceiling")
	# hall behind the doorway
	box(Vector3(0.05, 2.6, 4.0), Vector3(3.5, 1.3, -1.0), "hall")
	box(Vector3(1.5, 2.6, 0.05), Vector3(2.8, 1.3, -2.6), "hall")
	box(Vector3(1.5, 2.6, 0.05), Vector3(2.8, 1.3, 0.6), "hall")
	box(Vector3(1.6, 0.05, 4.0), Vector3(2.8, 2.6, -1.0), "ceiling")
	kn("coatRackStanding", Vector3(3.25, 0, -1.9), 0, KS * 0.95, {"wood": "wood_dark"})
	# outside: city / sky backdrop
	var sky: ShaderMaterial
	if style == "lofi" and tod == "dusk":
		sky = shader_mat("res://shaders/sky_night.gdshader", {"energy": 1.0, "sky_top": Color("2d3678"), "sky_mid": Color("c4628e"),
			"sky_low": Color("ffb36b"), "far_col": Color("7d5f9a"), "near_col": Color("3b3066"), "stars_on": 0.0, "moon_on": 0.0,
			"sun_on": 1.0, "lit_far": 0.05, "lit_near": 0.1})
	elif style == "lofi":
		sky = shader_mat("res://shaders/sky_night.gdshader", {"energy": 1.0})
	elif style == "toy":
		sky = shader_mat("res://shaders/sky_day.gdshader", {"energy": 1.05})
	else:
		sky = shader_mat("res://shaders/sky_day.gdshader", {"energy": 1.25, "sky_top": Color("dfe8f2"), "sky_low": Color("ffffff"),
			"far_col": Color("eef0f2"), "near_col": Color("e4e1dc"), "near_col2": Color("e9e6e1"), "cloud_col": Color("ffffff")})
	var bd := quad(Vector2(16, 8), Vector3(-1.0, 1.5, -6.5), sky)
	bd.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func window_wall(x0: float, x1: float, z: float) -> void:
	var ox0 := -1.80; var ox1 := -0.20; var oy0 := 0.98; var oy1 := 2.22
	var t := 0.1; var H := 2.58; var cx := (x0 + x1) * 0.5; var ocx := (ox0 + ox1) * 0.5
	box(Vector3(x1 - x0, oy0, t), Vector3(cx, oy0 * 0.5, z), "wall_back")
	box(Vector3(x1 - x0, H - oy1, t), Vector3(cx, (oy1 + H) * 0.5, z), "wall_back")
	box(Vector3(ox0 - x0, oy1 - oy0, t), Vector3((x0 + ox0) * 0.5, (oy0 + oy1) * 0.5, z), "wall_back")
	box(Vector3(x1 - ox1, oy1 - oy0, t), Vector3((ox1 + x1) * 0.5, (oy0 + oy1) * 0.5, z), "wall_back")
	box(Vector3(x1 - x0, 0.09, 0.02), Vector3(cx, 0.045, z + 0.06), "trim")            # baseboard
	var f := 0.055; var fd := 0.09
	box(Vector3(ox1 - ox0, f, fd), Vector3(ocx, oy1 - f * 0.5, z), "frame")
	box(Vector3(ox1 - ox0, f, fd), Vector3(ocx, oy0 + f * 0.5, z), "frame")
	box(Vector3(f, oy1 - oy0, fd), Vector3(ox0 + f * 0.5, (oy0 + oy1) * 0.5, z), "frame")
	box(Vector3(f, oy1 - oy0, fd), Vector3(ox1 - f * 0.5, (oy0 + oy1) * 0.5, z), "frame")
	box(Vector3(f * 0.8, oy1 - oy0, fd * 0.8), Vector3(ocx, (oy0 + oy1) * 0.5, z), "frame")   # mullion
	box(Vector3(ox1 - ox0, f * 0.8, fd * 0.8), Vector3(ocx, oy0 + (oy1 - oy0) * 0.72, z), "frame")  # transom
	box(Vector3(ox1 - ox0 + 0.18, 0.035, 0.24), Vector3(ocx, oy0 - 0.0175, z + 0.09), "sill")      # window sill
	var g := quad(Vector2(ox1 - ox0, oy1 - oy0), Vector3(ocx, (oy0 + oy1) * 0.5, z - 0.01), mat("glass"))
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

# ---------------------------------------------------------------- furniture & props
func build_props() -> void:
	var toyk := style == "toy"
	# desk under the window
	kn("desk", Vector3(-1.0, 0, -1.58), 0, KS, {"wood": "desk", "metal": "metal_dark"})
	var top := 0.768
	# chair, pushed back as if someone just got up
	kn("chairDesk", Vector3(-0.22, 0, -0.95), 232, KS, {"metalMedium": "chair_metal", "carpet": "chair_fabric"})
	# monitor (built from primitives so the screen is exact)
	var mon := node_at(Vector3(-0.85, top, -1.80), 0)
	box(Vector3(0.24, 0.012, 0.17), Vector3(0, 0.006, 0), "tech", Vector3.ZERO, mon)
	box(Vector3(0.045, 0.24, 0.03), Vector3(0, 0.13, -0.035), "tech", Vector3.ZERO, mon)
	box(Vector3(0.64, 0.38, 0.03), Vector3(0, 0.33, -0.012), "tech", Vector3.ZERO, mon)
	monitor_screen = quad(Vector2(0.605, 0.345), Vector3(0, 0.335, 0.0045), screen_mat(1.0, 9.0), Vector3.ZERO, mon)
	# sticky notes on the bezel
	note(mon, Vector3(0.352, 0.462, 0.006), -8, "note1", "аренда\nдо 25-го")
	note(mon, Vector3(0.358, 0.392, 0.006), 6, "note2", "позвонить\nмаме")
	note(mon, Vector3(-0.352, 0.2, 0.006), 4, "note3", "не лезть\nв прод!")
	# keyboard + mouse (Kenney)
	kn("computerKeyboard", Vector3(-0.85, top, -1.45), 0, KS * 0.8, {"metalDark": "tech", "metalMedium": "tech_key"})
	kn("computerMouse", Vector3(-0.52, top, -1.42), 0, KS * 0.8, {"metalDark": "tech"})
	# the old laptop ("Hello, World!") on the left, angled to the chair
	var lap := node_at(Vector3(-1.42, top, -1.52), 22)
	box(Vector3(0.34, 0.016, 0.235), Vector3(0, 0.008, 0), "laptop", Vector3.ZERO, lap)
	box(Vector3(0.3, 0.003, 0.1), Vector3(0, 0.017, -0.035), "tech_key", Vector3.ZERO, lap)
	var hinge := node_at(Vector3(0, 0.016, -0.1175), 0, lap)
	hinge.rotation_degrees.x = -16
	box(Vector3(0.34, 0.23, 0.009), Vector3(0, 0.115, 0), "laptop", Vector3.ZERO, hinge)
	quad(Vector2(0.31, 0.2), Vector3(0, 0.118, 0.0055), screen_mat(7.0, 4.0), Vector3.ZERO, hinge)
	# desk lamp at the left back corner
	var lamp := kn("lampSquareTable", Vector3(-1.58, top, -1.82), 30, KS * 0.85, {"lamp": "lamp_shade", "metal": "metal_dark"})
	for mi in lamp.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# mug + a stack of papers
	var mug := node_at(Vector3(-0.42, top, -1.62), 0)
	var cy := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.042; cm.bottom_radius = 0.038; cm.height = 0.1; cm.radial_segments = 20
	cy.mesh = cm; cy.material_override = mat("mug"); cy.position.y = 0.05
	mug.add_child(cy)
	var hd := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.018; tm.outer_radius = 0.03
	hd.mesh = tm; hd.material_override = mat("mug"); hd.position = Vector3(0.045, 0.05, 0); hd.rotation_degrees.x = 90
	mug.add_child(hd)
	box(Vector3(0.21, 0.02, 0.29), Vector3(-0.3, top + 0.01, -1.4), "white", Vector3(0, 12, 0))
	# plant between desk and bookcase
	kn("pottedPlant", Vector3(0.18, 0, -1.72), 15, KS, {"wood": "pot", "woodDark": "soil", "plant": "plant"})
	# bookcase in the back-right corner
	kn("bookcaseOpen", Vector3(1.2, 0, -1.74), 0, KS, {"wood": "wood"})
	var bmap := {"carpetDarker": "book1", "carpetWhite": "book2", "plant": "book3", "metal": "book4"}
	var bmap2 := {"carpetDarker": "book3", "carpetWhite": "book4", "plant": "book1", "metal": "book2"}
	kn("books", Vector3(0.98, 0.055, -1.72), 0, KS, bmap)
	kn("cardboardBoxOpen", Vector3(1.38, 0.055, -1.74), 0, KS * 0.5, {"wood": "box", "woodDark": "box_dark"})
	kn("books", Vector3(0.99, 0.49, -1.72), 0, KS, bmap2)
	kn("books", Vector3(1.3, 0.49, -1.72), 180, KS, bmap)
	kn("books", Vector3(1.1, 0.93, -1.72), 0, KS, bmap)
	kn("plantSmall1", Vector3(1.42, 0.93, -1.74), 0, KS, {"wood": "pot", "plant": "plant"})
	kn("books", Vector3(0.97, 1.37, -1.72), 180, KS, bmap2)
	kn("speakerSmall", Vector3(1.4, 1.37, -1.72), 0, KS * 0.8, {"wood": "wood_dark", "metalMedium": "tech"})
	kn("plantSmall2", Vector3(1.0, 1.77, -1.78), 0, KS, {"wood": "pot", "plant": "plant"})
	kn("cardboardBoxClosed", Vector3(1.38, 1.77, -1.8), 8, KS * 0.6, {"wood": "box", "woodDark": "box_dark"})
	# moving boxes - just moved in
	kn("cardboardBoxClosed", Vector3(1.55, 0, 0.45), -12, KS * 0.8, {"wood": "box", "woodDark": "box_dark"})
	kn("cardboardBoxClosed", Vector3(1.5, 0.45, 0.5), 9, KS * 0.65, {"wood": "box", "woodDark": "box_dark"})
	kn("cardboardBoxOpen", Vector3(1.45, 0, 1.15), 70, KS * 0.7, {"wood": "box", "woodDark": "box_dark"})
	# wall calendar on the right wall
	var cal := node_at(Vector3(1.985, 1.5, 0.02), -90)
	box(Vector3(0.3, 0.42, 0.008), Vector3.ZERO, "white", Vector3.ZERO, cal)
	box(Vector3(0.3, 0.1, 0.01), Vector3(0, 0.16, 0.002), "poster_a", Vector3.ZERO, cal)
	# bed along the left wall
	var kk_map := {"furniture_texture": "white"} if style == "clay" else {"__keep_all": true}
	spawn(KK + "bed_single_A.gltf", Vector3(-1.42, 0, 0.0), 0, 0.72, kk_map)
	if toyk:
		spawn(KK + "rug_oval_A.gltf", Vector3(0.45, 0, 0.35), 90, 0.8, kk_map)
	else:
		kn("rugRectangle", Vector3(0.45, 0.002, 0.35), 90, KS * 0.75, {"carpet": "rug", "carpetDarker": "rug2"})
	# poster above the bed
	var pst := node_at(Vector3(-1.985, 1.6, 0.35), 90)
	box(Vector3(0.56, 0.76, 0.012), Vector3.ZERO, "poster_a", Vector3.ZERO, pst)
	box(Vector3(0.44, 0.3, 0.004), Vector3(0, -0.16, 0.008), "poster_b", Vector3.ZERO, pst)
	var lbl := Label3D.new()
	lbl.text = "</>"
	lbl.font = load("res://assets/fonts/Nunito-900.ttf")
	lbl.font_size = 160
	lbl.pixel_size = 0.0012
	lbl.modulate = col("poster_ink")
	lbl.outline_size = 0
	lbl.shaded = true
	lbl.position = Vector3(0, 0.14, 0.012)
	pst.add_child(lbl)
	var lbl2 := lbl.duplicate()
	lbl2.text = "HELLO,\nWORLD!"
	lbl2.font_size = 64
	lbl2.position = Vector3(0, -0.16, 0.014)
	lbl2.modulate = col("poster_ink")
	pst.add_child(lbl2)
	# fairy lights over the window
	var n := 13
	for i in n:
		var t := float(i) / float(n - 1)
		var x := lerpf(-1.92, -0.08, t)
		var y := 2.36 - 0.14 * (1.0 - pow(2.0 * t - 1.0, 2.0)) + 0.02 * sin(t * 40.0)
		var b := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = 0.018; sm.height = 0.036; sm.radial_segments = 8; sm.rings = 4
		b.mesh = sm
		b.material_override = mat("bulb")
		b.position = Vector3(x, y, -1.95)
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(b)

func note(parent: Node3D, pos: Vector3, rz: float, key: String, txt: String) -> void:
	var q := quad(Vector2(0.06, 0.06), pos, mat(key), Vector3(0, 0, rz), parent)
	var l := Label3D.new()
	l.text = txt
	l.font = load("res://assets/fonts/Nunito-800.ttf")
	l.font_size = 48
	l.pixel_size = 0.00018
	l.modulate = Color("3a2c4a")
	l.outline_size = 0
	l.shaded = true
	l.line_spacing = -6
	l.position = Vector3(0, 0, 0.0012)
	q.add_child(l)

func build_people() -> void:
	var pal := spawn(CH + "Male_LongSleeve.fbx", Vector3(2.32, 0, -1.02), -90, 0.355, {})
	var ap: AnimationPlayer = pal.find_children("*", "AnimationPlayer", true, false)[0]
	ap.play("HumanArmature|Man_Idle")
	ap.seek(0.6, true)
	for mi in pal.find_children("*", "MeshInstance3D", true, false):
		mi.extra_cull_margin = 2.0

# ---------------------------------------------------------------- light & environment
func omni(pos: Vector3, c: Color, energy: float, rng: float, shadow := true) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos; l.light_color = c; l.light_energy = energy; l.omni_range = rng
	l.shadow_enabled = shadow
	add_child(l)
	return l

func sun(dir: Vector3, c: Color, energy: float, soft := 0.0) -> DirectionalLight3D:
	var l := DirectionalLight3D.new()
	l.transform = Transform3D(Basis.looking_at(dir.normalized(), Vector3.UP), Vector3.ZERO)
	l.light_color = c; l.light_energy = energy
	l.shadow_enabled = true
	l.directional_shadow_max_distance = 12.0
	l.light_angular_distance = soft
	add_child(l)
	return l

func lights() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.glow_enabled = true
	env.ssao_enabled = true
	env.adjustment_enabled = true
	var top := 0.768
	match style:
		"lofi":
			env.background_color = Color("0b0d22")
			env.ambient_light_color = Color("39467e")
			env.ambient_light_energy = 0.8
			env.tonemap_exposure = 1.15
			env.glow_intensity = 0.9
			env.glow_bloom = 0.08
			env.glow_hdr_threshold = 0.9
			env.ssao_radius = 0.5; env.ssao_intensity = 1.6
			env.adjustment_saturation = 1.12; env.adjustment_contrast = 1.04
			omni(Vector3(-1.5, top + 0.3, -1.64), Color("ffad5e"), (1.1 if tod == "night" else 0.7) * (0.7 if frame == "code" else 1.0), 3.0)   # desk lamp
			omni(Vector3(-0.85, top + 0.33, -1.45), Color("6fa6ff"), 1.1, 2.2, false)      # monitor glow
			omni(Vector3(-1.38, top + 0.16, -1.48), Color("8fb6ff"), 0.35, 1.0, false)   # laptop
			omni(Vector3(-1.4, 2.3, -1.85), Color("ffb870"), 0.35, 1.5, false)           # fairy lights
			omni(Vector3(-0.6, 2.3, -1.85), Color("ffb870"), 0.35, 1.5, false)
			omni(Vector3(2.6, 2.3, -1.0), Color("ffb262"), 3.0, 4.2)                     # hall lamp
			omni(Vector3(1.55, 1.75, -0.75), Color("ffb878"), 0.35, 1.3, false)          # warm fill on the visitor
			if tod == "dusk":
				sun(Vector3(1.0, -0.3, 0.85), Color("ff9a5c"), 3.2, 0.6)                  # low sunset sun
				env.ambient_light_color = Color("4d4f96")
				env.ambient_light_energy = 0.85
			else:
				sun(Vector3(0.35, -0.55, 1.0), Color("8094ff"), 0.45)                    # moonlight
			outline(Color(0.16, 0.13, 0.30), 1.5)
		"toy":
			env.background_color = Color("bfe3ff")
			env.ambient_light_color = Color("c4dcff")
			env.ambient_light_energy = 0.5
			env.tonemap_exposure = 1.0
			env.glow_intensity = 0.4
			env.glow_bloom = 0.04
			env.glow_hdr_threshold = 1.2
			env.ssao_radius = 0.6; env.ssao_intensity = 1.4
			env.adjustment_saturation = 1.2; env.adjustment_contrast = 1.04
			sun(Vector3(0.55, -0.62, 1.0), Color("ffe9c8"), 3.4, 1.2)
			omni(Vector3(0.2, 2.2, 0.2), Color("fff6ea"), 0.45, 4.5, false)             # fill
			env.sdfgi_enabled = true
			env.sdfgi_energy = 1.0
			env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
			env.tonemap_exposure = 1.05
			omni(Vector3(2.85, 2.25, -1.0), Color("fff0d8"), 1.2, 4.0)                  # hall
		"clay":
			env.background_color = Color("f4f2ee")
			env.ambient_light_color = Color("fbf3ea")
			env.ambient_light_energy = 1.0
			env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
			env.tonemap_exposure = 1.3
			env.glow_intensity = 0.35
			env.glow_hdr_threshold = 1.3
			env.ssao_radius = 0.9; env.ssao_intensity = 2.0
			env.adjustment_saturation = 1.08; env.adjustment_contrast = 1.06
			sun(Vector3(0.55, -0.62, 1.0), Color("fff3e3"), 3.0, 2.0)
			omni(Vector3(0.2, 2.2, 0.4), Color("fff8f0"), 0.3, 4.5, false)
			env.sdfgi_enabled = true
			env.sdfgi_energy = 1.2
			omni(Vector3(2.85, 2.25, -1.0), Color("fff3e6"), 0.9, 4.0)
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

func outline(c: Color, thick: float) -> void:
	var q := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(2, 2)
	q.mesh = qm
	q.extra_cull_margin = 16384.0
	var forward_plus := RenderingServer.get_current_rendering_method() == "forward_plus"
	var osh := "res://shaders/outline.gdshader" if forward_plus else "res://shaders/outline_depth.gdshader"
	q.material_override = shader_mat(osh, {"line_color": c, "thickness": thick * ss})
	q.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(q)

func camera() -> void:
	cam = Camera3D.new()
	cam.fov = 54.0
	cam.near = 0.05
	add_child(cam)
	if frame == "hud":
		cam.look_at_from_position(Vector3(-0.12, 1.6, 1.93), Vector3(0.05, 0.98, -1.8), Vector3.UP)
	elif frame == "code":
		cam.fov = 42.0
		cam.look_at_from_position(Vector3(-0.87, 1.17, -1.05), Vector3(-0.85, 1.07, -1.81), Vector3.UP)
	else:
		cam.look_at_from_position(Vector3(-0.12, 1.6, 1.93), Vector3(0.42, 1.0, -1.8), Vector3.UP)
	cam.current = true

func capture() -> void:
	for i in frames:
		await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(out_path)
	print("saved ", out_path, " ", img.get_size())
	get_tree().quit()

# ---------------------------------------------------------------- UI (lofi palette)
const UI_BG := Color(0.078, 0.094, 0.188, 0.84)
const UI_BG2 := Color("1b2042")
const UI_LINE := Color("2f3763")
const UI_TEXT := Color("ece9f7")
const UI_DIM := Color("9aa1c6")
const UI_WARM := Color("ffb35c")   # life: energy, money, people
const UI_COLD := Color("6fb6ff")   # work: focus, progress
const UI_MINT := Color("7be0b5")   # reserved: interactive
const UI_BUG := Color("ff5c7a")    # bugs, deadlines
const T_UI := Color("5ec8ff")
const T_LOGIC := Color("c39bff")
const T_DATA := Color("ffcf66")
const T_NET := Color("ff9b6b")
const T_QA := Color("e4e7f7")

func fonts() -> void:
	var dv := FontFile.new()
	dv.load_dynamic_font("/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf")
	f_mono = FontFile.new()
	f_mono.load_dynamic_font("res://assets/fonts/JetBrainsMono-Regular.ttf")
	f_mono.fallbacks = [dv]
	f_monob = FontFile.new()
	f_monob.load_dynamic_font("res://assets/fonts/JetBrainsMono-Bold.ttf")
	f_monob.fallbacks = [dv]
	f_nun = load("res://assets/fonts/Nunito-800.ttf")
	f_nun.fallbacks = [f_monob, dv]
	f_nun9 = load("res://assets/fonts/Nunito-900.ttf")
	f_nun9.fallbacks = [f_monob, dv]

func sb(bg: Color, r := 14.0, border := Color(0, 0, 0, 0), bw := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(int(r))
	if bw > 0:
		s.border_color = border
		s.set_border_width_all(bw)
	s.anti_aliasing = true
	return s

func pnl(parent: Control, pos: Vector2, size: Vector2, style: StyleBox) -> Panel:
	var p := Panel.new()
	p.position = pos
	p.size = size
	p.add_theme_stylebox_override("panel", style)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	return p

func lbl(parent: Control, text: String, pos: Vector2, fsize: int, c: Color, font: Font = null, width := 0.0, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.add_theme_font_override("font", font if font else f_nun)
	l.add_theme_font_size_override("font_size", fsize)
	l.add_theme_color_override("font_color", c)
	if width > 0.0:
		l.size = Vector2(width, fsize * 1.4)
		l.horizontal_alignment = align
	parent.add_child(l)
	return l

func pbar(parent: Control, pos: Vector2, size: Vector2, frac: float, fill: Color, bg := Color(1, 1, 1, 0.10)) -> void:
	pnl(parent, pos, size, sb(bg, size.y * 0.5))
	if frac > 0.0:
		pnl(parent, pos, Vector2(maxf(size.x * frac, size.y), size.y), sb(fill, size.y * 0.5))

func dot(parent: Control, center: Vector2, r: float, c: Color, border := Color(0, 0, 0, 0), bw := 0) -> Panel:
	return pnl(parent, center - Vector2(r, r), Vector2(r, r) * 2.0, sb(c, r, border, bw))

func ui_root() -> Control:
	var layer := CanvasLayer.new()
	add_child(layer)
	var root := Control.new()
	root.size = get_viewport().get_visible_rect().size
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(root)
	return root

# --- exploring the room: time, order, money, energy, a message, touch controls
func build_hud() -> void:
	var R := ui_root()
	var W := R.size.x
	var H := R.size.y
	# clock
	var c := pnl(R, Vector2(28, 24), Vector2(292, 84), sb(UI_BG, 18))
	lbl(c, "19:40", Vector2(20, 6), 44, UI_TEXT, f_nun9)
	lbl(c, "ЧЕТВЕРГ", Vector2(150, 14), 15, UI_DIM, f_nun9)
	lbl(c, "день 3 · вечер", Vector2(150, 38), 18, UI_WARM)
	# current order
	var q := pnl(R, Vector2(28, 120), Vector2(410, 112), sb(UI_BG, 18))
	pnl(q, Vector2(0, 18), Vector2(5, 76), sb(UI_MINT, 2))
	lbl(q, "ЗАКАЗ", Vector2(22, 10), 15, UI_MINT, f_nun9)
	lbl(q, "Сайт для шаурмичной Ашота", Vector2(22, 32), 23, UI_TEXT, f_nun9)
	lbl(q, "до пятницы 18:00  ·  12 000 ₽", Vector2(22, 68), 18, UI_DIM)
	# money + energy
	var m := pnl(R, Vector2(W - 28 - 270, 24), Vector2(270, 112), sb(UI_BG, 18))
	lbl(m, "3 450 ₽", Vector2(20, 6), 34, UI_WARM, f_nun9, 230, HORIZONTAL_ALIGNMENT_RIGHT)
	lbl(m, "ЭНЕРГИЯ", Vector2(20, 60), 14, UI_DIM, f_nun9)
	lbl(m, "62", Vector2(20, 54), 20, UI_WARM, f_nun9, 230, HORIZONTAL_ALIGNMENT_RIGHT)
	pbar(m, Vector2(20, 86), Vector2(230, 10), 0.62, UI_WARM)
	# message toast
	var n := pnl(R, Vector2(W - 28 - 430, 150), Vector2(430, 96), sb(UI_BG, 18, UI_LINE, 2))
	dot(n, Vector2(46, 46), 26, Color("ff9b6b"))
	lbl(n, "А", Vector2(20, 26), 26, Color("2a1d22"), f_nun9, 52, HORIZONTAL_ALIGNMENT_CENTER)
	lbl(n, "ПИНГ  ·  Ашот", Vector2(86, 12), 15, UI_DIM, f_nun9)
	lbl(n, "Брат, к пятнице успеешь?\nКнопку «Заказать» — большую!", Vector2(86, 34), 18, UI_TEXT)
	# crosshair + interaction prompt
	dot(R, Vector2(W * 0.5, H * 0.5), 4, Color(1, 1, 1, 0.85))
	var pr := pnl(R, Vector2(W * 0.5 - 150, H * 0.5 + 34), Vector2(300, 52), sb(UI_BG, 26))
	dot(pr, Vector2(27, 26), 15, Color(0, 0, 0, 0), UI_MINT, 3)
	dot(pr, Vector2(27, 26), 6, UI_MINT)
	lbl(pr, "Сесть за компьютер", Vector2(54, 11), 22, UI_TEXT, f_nun9)
	# touch controls
	dot(R, Vector2(170, H - 160), 104, Color(1, 1, 1, 0.05), Color(1, 1, 1, 0.28), 3)
	dot(R, Vector2(186, H - 172), 44, Color(1, 1, 1, 0.22), Color(1, 1, 1, 0.35), 2)
	dot(R, Vector2(W - 170, H - 170), 74, Color(UI_MINT.r, UI_MINT.g, UI_MINT.b, 0.18), UI_MINT, 4)
	lbl(R, "СЕСТЬ", Vector2(W - 244, H - 186), 22, UI_MINT, f_nun9, 148, HORIZONTAL_ALIGNMENT_CENTER)
	dot(R, Vector2(W - 330, H - 92), 44, Color(UI_BG.r, UI_BG.g, UI_BG.b, 0.6), Color(1, 1, 1, 0.3), 2)
	pnl(R, Vector2(W - 341, H - 110), Vector2(22, 36), sb(Color(0, 0, 0, 0), 6, UI_TEXT, 3))
	lbl(R, "телефон", Vector2(W - 380, H - 44), 15, UI_DIM, f_nun9, 100, HORIZONTAL_ALIGNMENT_CENTER)

# --- the code session: IDE on the monitor (in the world) + autocomplete cards on screen
func build_code_ui() -> void:
	# 1) the IDE lives on the in-world monitor through a SubViewport
	var sv := SubViewport.new()
	sv.size = Vector2i(1600, 912)
	sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	sv.transparent_bg = false
	add_child(sv)
	var ide := Control.new()
	ide.size = Vector2(1600, 912)
	sv.add_child(ide)
	build_ide(ide)
	var sm := ShaderMaterial.new()
	var sh := Shader.new()
	sh.code = "shader_type spatial;\nrender_mode unshaded, fog_disabled, shadows_disabled;\nuniform sampler2D tex : source_color, filter_linear_mipmap;\nuniform float energy = 1.0;\nvoid fragment() { ALBEDO = texture(tex, UV).rgb * energy; }\n"
	sm.shader = sh
	sm.set_shader_parameter("tex", sv.get_texture())
	sm.set_shader_parameter("energy", 1.08)
	monitor_screen.material_override = sm
	# 2) screen-space layer: turn, focus, intents, hand of cards, deck, build button
	var R := ui_root()
	var W := R.size.x
	var H := R.size.y
	var tp := pnl(R, Vector2(28, 24), Vector2(300, 96), sb(UI_BG, 18))
	lbl(tp, "21:00", Vector2(20, 6), 36, UI_TEXT, f_nun9)
	lbl(tp, "ход 3 из 8", Vector2(140, 18), 18, UI_DIM, f_nun9)
	lbl(tp, "ФОКУС", Vector2(20, 60), 14, UI_DIM, f_nun9)
	for i in 3:
		var filled := i < 2
		dot(tp, Vector2(104 + i * 30, 68), 10, UI_COLD if filled else Color(0, 0, 0, 0), UI_COLD, 0 if filled else 2)
	var ip := pnl(R, Vector2(W - 28 - 360, 24), Vector2(360, 96), sb(UI_BG, 18))
	pnl(ip, Vector2(18, 20), Vector2(6, 22), sb(UI_BUG, 2))
	lbl(ip, "Дедлайн через 6 ч", Vector2(34, 12), 21, UI_TEXT, f_nun9)
	pnl(ip, Vector2(18, 58), Vector2(6, 22), sb(UI_WARM, 2))
	lbl(ip, "через 2 ч: правки от Ашота", Vector2(34, 52), 19, UI_DIM)
	# hand
	var cards := [
		["Вёрстка", 1, T_UI, "+2 Интерфейс", "", false],
		["Запрос к базе", 2, T_DATA, "+3 Данные", "", true],
		["Копипаста", 0, T_LOGIC, "+3 Логика", "прячет баг", false],
		["Тест", 1, T_QA, "Вскрыть баги", "в одной фиче", false],
	]
	var cw := 248.0
	var ch := 158.0
	var gap := 18.0
	var x0 := (W - (cw * 4 + gap * 3)) * 0.5
	for i in cards.size():
		var cd: Array = cards[i]
		var sel: bool = cd[5]
		var y := H - ch - 26 - (26 if sel else 0)
		var st := sb(Color("171c38"), 16, UI_MINT if sel else UI_LINE, 3 if sel else 2)
		if sel:
			st.shadow_color = Color(UI_MINT.r, UI_MINT.g, UI_MINT.b, 0.35)
			st.shadow_size = 16
		var c := pnl(R, Vector2(x0 + i * (cw + gap), y), Vector2(cw, ch), st)
		pnl(c, Vector2(16, 14), Vector2(40, 6), sb(cd[2], 3))
		for k in 2:
			var on: bool = k < int(cd[1])
			dot(c, Vector2(cw - 30 - k * 24, 18), 8, UI_COLD if on else Color(0, 0, 0, 0), UI_COLD if on else Color(1, 1, 1, 0.25), 0 if on else 2)
		lbl(c, cd[0], Vector2(16, 32), 25, UI_TEXT, f_nun9)
		lbl(c, cd[3], Vector2(16, 76), 21, cd[2])
		if cd[4] != "":
			var risky: bool = cd[0] == "Копипаста"
			lbl(c, ("? " if risky else "") + cd[4], Vector2(16, 108), 18, UI_BUG if risky else UI_DIM)
	# deck, discard, tech debt
	pnl(R, Vector2(x0 - 172, H - 182), Vector2(150, 172), sb(UI_BG, 18))
	pnl(R, Vector2(x0 + cw * 4 + gap * 3 + 22, H - 182), Vector2(206, 172), sb(UI_BG, 18))
	var dk := Vector2(x0 - 150, H - 150)
	pnl(R, dk + Vector2(10, -10), Vector2(86, 116), sb(Color("101430"), 12, UI_LINE, 2))
	pnl(R, dk, Vector2(86, 116), sb(Color("171c38"), 12, UI_LINE, 2))
	lbl(R, "6", dk + Vector2(0, 26), 40, UI_TEXT, f_nun9, 86, HORIZONTAL_ALIGNMENT_CENTER)
	lbl(R, "колода", dk + Vector2(-10, 118), 15, UI_DIM, f_nun9, 106, HORIZONTAL_ALIGNMENT_CENTER)
	var dx := x0 + cw * 4 + gap * 3 + 40
	lbl(R, "сброс 3", Vector2(dx, H - 170), 17, UI_DIM, f_nun9)
	var td := pnl(R, Vector2(dx, H - 136), Vector2(150, 36), sb(Color(UI_BUG.r, UI_BUG.g, UI_BUG.b, 0.16), 18, UI_BUG, 2))
	lbl(td, "техдолг ×1", Vector2(0, 5), 17, UI_BUG, f_nun9, 150, HORIZONTAL_ALIGNMENT_CENTER)
	var bb := pnl(R, Vector2(dx, H - 80), Vector2(170, 52), sb(UI_MINT, 26))
	lbl(bb, "Сборка  ▶", Vector2(0, 9), 23, Color("10231c"), f_nun9, 170, HORIZONTAL_ALIGNMENT_CENTER)

func build_ide(R: Control) -> void:
	var W := R.size.x
	var H := R.size.y
	pnl(R, Vector2.ZERO, R.size, sb(Color("11152a"), 0))
	# title bar with tabs
	pnl(R, Vector2.ZERO, Vector2(W, 58), sb(Color("0c0f20"), 0))
	pnl(R, Vector2(456, 10), Vector2(230, 48), sb(Color("11152a"), 8))
	lbl(R, "order.js", Vector2(480, 18), 24, UI_TEXT, f_mono)
	lbl(R, "menu.css", Vector2(716, 18), 24, UI_DIM, f_mono)
	for i in 3:
		dot(R, Vector2(26 + i * 26, 29), 7, [Color("ff6b6b"), Color("ffd166"), Color("7be08a")][i])
	lbl(R, "shawarma-site", Vector2(116, 16), 24, UI_DIM, f_monob)
	# left panel: order features
	pnl(R, Vector2(0, 58), Vector2(440, H - 58 - 40), sb(Color("0f1326"), 0))
	lbl(R, "ЗАКАЗ · ШАУРМА У АШОТА", Vector2(26, 80), 20, UI_DIM, f_monob)
	var feats := [["Интерфейс", T_UI, 4, 5, false], ["Логика", T_LOGIC, 2, 4, false], ["Данные", T_DATA, 1, 3, true], ["Сеть", T_NET, 0, 2, false]]
	for i in feats.size():
		var f: Array = feats[i]
		var y := 130 + i * 96
		dot(R, Vector2(36, y + 16), 8, f[1])
		lbl(R, f[0], Vector2(56, y), 27, UI_TEXT, f_nun9)
		lbl(R, "%d/%d" % [f[2], f[3]], Vector2(300, y + 2), 25, UI_DIM, f_mono, 110, HORIZONTAL_ALIGNMENT_RIGHT)
		pbar(R, Vector2(28, y + 46), Vector2(380, 14), float(f[2]) / float(f[3]), f[1])
		if f[4]:
			var bg := pnl(R, Vector2(200, y), Vector2(40, 34), sb(Color(UI_BUG.r, UI_BUG.g, UI_BUG.b, 0.2), 8, UI_BUG, 2))
			lbl(bg, "?", Vector2(0, -1), 26, UI_BUG, f_monob, 40, HORIZONTAL_ALIGNMENT_CENTER)
	lbl(R, "КАЧЕСТВО", Vector2(26, 530), 20, UI_DIM, f_monob)
	lbl(R, "★★★☆☆", Vector2(24, 556), 40, UI_WARM, f_mono)
	lbl(R, "БАГИ", Vector2(26, 626), 20, UI_DIM, f_monob)
	lbl(R, "найдено 1 · скрыто ?", Vector2(26, 652), 24, UI_TEXT, f_mono)
	# code with gutter
	var lines: Array = preload("res://code_lines.gd").LINES
	var lh := 38.0
	var y0 := 78.0
	pnl(R, Vector2(440, y0 + 18 * lh - 4), Vector2(W - 440, lh), sb(Color(1, 1, 1, 0.045), 0))
	for i in lines.size():
		lbl(R, str(i + 1), Vector2(452, y0 + i * lh), 24, Color("3c4470"), f_mono, 50, HORIZONTAL_ALIGNMENT_RIGHT)
		var rt := RichTextLabel.new()
		rt.bbcode_enabled = true
		rt.text = lines[i]
		rt.fit_content = true
		rt.scroll_active = false
		rt.autowrap_mode = TextServer.AUTOWRAP_OFF
		rt.position = Vector2(530, y0 + i * lh)
		rt.size = Vector2(W - 540, lh)
		rt.add_theme_font_override("normal_font", f_mono)
		rt.add_theme_font_size_override("normal_font_size", 25)
		R.add_child(rt)
	# cursor + autocomplete popup (the same four snippets as the hand)
	var cx := 530.0 + 13 * 15.0
	var cy := y0 + 18 * lh
	pnl(R, Vector2(cx, cy + 2), Vector2(3, 30), sb(Color.WHITE, 1))
	var pop := pnl(R, Vector2(cx + 8, cy - (4 * 46 + 16) - 4), Vector2(470, 4 * 46 + 16), sb(Color("1b2045"), 10, Color("3a4378"), 2))
	var items := [["Вёрстка", T_UI], ["Запрос к базе", T_DATA], ["Копипаста", T_LOGIC], ["Тест", T_QA]]
	for i in items.size():
		var it: Array = items[i]
		if i == 1:
			pnl(pop, Vector2(6, 8 + i * 46), Vector2(458, 44), sb(Color(UI_MINT.r, UI_MINT.g, UI_MINT.b, 0.18), 6))
		dot(pop, Vector2(28, 30 + i * 46), 7, it[1])
		lbl(pop, it[0], Vector2(48, 13 + i * 46), 25, UI_TEXT, f_mono)
	# status bar
	pnl(R, Vector2(0, H - 40), Vector2(W, 40), sb(Color("0c0f20"), 0))
	lbl(R, "Ln 19, Col 13   UTF-8   JavaScript", Vector2(20, H - 34), 20, UI_DIM, f_mono)
	dot(R, Vector2(W - 200, H - 20), 6, UI_MINT)
	lbl(R, "Ашот онлайн", Vector2(W - 186, H - 34), 20, UI_DIM, f_mono)
