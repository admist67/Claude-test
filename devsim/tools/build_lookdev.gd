extends SceneTree
## Builds scenes/lookdev/lookdev.tscn: the hero's rented room in the final style, from the pack
## models (fitted and recolored on import) plus a few exact primitives (monitor, laptop, notes).
## Run from devsim/: godot --headless --path . -s tools/build_lookdev.gd

const OUT := "res://scenes/lookdev/lookdev.tscn"
const KF := "res://assets/kenney_furniture/"
const KK := "res://assets/kaykit_furniture/"
const QP := "res://assets/quaternius_people/"
const QF := "res://assets/quaternius_furniture/"
const MAT := "res://assets/materials/"
const TOP := 0.768  # desk top

var top: Node3D
var pal: Dictionary
var _meshes := {}


func _initialize() -> void:
	pal = JSON.parse_string(FileAccess.get_file_as_string("res://data/palette.json"))
	top = Node3D.new()
	top.name = "Lookdev"
	top.set_script(load("res://scenes/lookdev/lookdev.gd"))
	build_environment()
	build_shell()
	build_furniture()
	build_desk()
	build_decor()
	build_people()
	build_lights()
	build_player()
	build_ui()
	var ps := PackedScene.new()
	var err := ps.pack(top)
	if err == OK:
		err = ResourceSaver.save(ps, OUT)
	print("build_lookdev: %s -> %s (%d nodes)" % [OUT, error_string(err), _count(top)])
	top.free()
	quit(0 if err == OK else 1)


func _count(n: Node) -> int:
	var c := 1
	for k in n.get_children():
		c += _count(k)
	return c


# ------------------------------------------------------------------ helpers
func add(n: Node, parent: Node = null, nm := "") -> Node:
	if nm != "":
		n.name = nm
	(parent if parent else top).add_child(n, true)
	n.owner = top
	return n


func group(nm: String, pos := Vector3.ZERO, rot_y := 0.0, parent: Node = null) -> Node3D:
	var g := Node3D.new()
	g.position = pos
	g.rotation_degrees.y = rot_y
	add(g, parent, nm)
	return g


func model(
	path: String, nm: String, pos: Vector3, rot_y := 0.0, s := 1.0, parent: Node = null
) -> Node3D:
	var n: Node3D = load(path).instantiate()
	n.position = pos
	n.rotation_degrees.y = rot_y
	n.scale = Vector3.ONE * s
	add(n, parent, nm)
	return n


func mat(key: String) -> Material:
	return load(MAT + key + ".tres")


func col(hex: String) -> Color:
	return Color(hex)


func box(
	nm: String, size: Vector3, pos: Vector3, key: String, parent: Node = null, rot := Vector3.ZERO
) -> MeshInstance3D:
	var k := "box%s" % size
	if not _meshes.has(k):
		var bm := BoxMesh.new()
		bm.size = size
		_meshes[k] = bm
	var mi := MeshInstance3D.new()
	mi.mesh = _meshes[k]
	mi.material_override = mat(key)
	mi.position = pos
	mi.rotation_degrees = rot
	add(mi, parent, nm)
	return mi


func quad(
	nm: String, size: Vector2, pos: Vector3, m: Material, parent: Node = null, rot := Vector3.ZERO
) -> MeshInstance3D:
	var qm := QuadMesh.new()
	qm.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = qm
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = rot
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add(mi, parent, nm)
	return mi


func shader_mat(path: String, params := {}) -> ShaderMaterial:
	var sm := ShaderMaterial.new()
	sm.shader = load(path)
	for k in params:
		sm.set_shader_parameter(k, params[k])
	return sm


func label3d(
	nm: String,
	text: String,
	pos: Vector3,
	font: String,
	px: int,
	pixel: float,
	c: Color,
	parent: Node
) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = load(font)
	l.font_size = px
	l.pixel_size = pixel
	l.modulate = c
	l.outline_size = 0
	l.shaded = true
	l.alpha_cut = Label3D.ALPHA_CUT_DISCARD
	l.position = pos
	add(l, parent, nm)
	return l


func solid(nm: String, size: Vector3, pos: Vector3, body: Node) -> void:
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	cs.position = pos
	add(cs, body, nm)


func omni(
	nm: String,
	pos: Vector3,
	c: String,
	energy: float,
	rng: float,
	shadow := false,
	parent: Node = null
) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = pos
	l.light_color = col(c)
	l.light_energy = energy
	l.omni_range = rng
	l.shadow_enabled = shadow
	if shadow:
		l.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
		l.shadow_blur = 1.5
	add(l, parent, nm)
	return l


# ------------------------------------------------------------------ world
func build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = col("#0b0d22")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = col("#39467e")
	env.ambient_light_energy = 0.85
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.15
	env.glow_enabled = true
	env.glow_intensity = 0.9
	env.glow_bloom = 0.08
	env.glow_hdr_threshold = 0.9
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.04
	var we := WorldEnvironment.new()
	we.environment = env
	add(we, null, "WorldEnvironment")


func build_shell() -> void:
	var shell := group("Room")
	# back wall: the window on the left (exact primitives), a plain Kenney wall on the right
	_window_wall(shell, -2.0, 0.0, -2.05)
	model(KF + "wall.fbx", "WallBackRight", Vector3(1, 0, -2.05), 0, 1, shell)
	model(KF + "wall.fbx", "WallLeftBack", Vector3(-2.05, 0, -1), 90, 1, shell)
	model(KF + "wall.fbx", "WallLeftFront", Vector3(-2.05, 0, 1), 90, 1, shell)
	model(KF + "wallDoorway.fbx", "WallDoor", Vector3(2.05, 0, -1), 90, 1, shell)
	model(KF + "wall.fbx", "WallRightFront", Vector3(2.05, 0, 1), 90, 1, shell)
	model(KF + "wall.fbx", "WallFrontLeft", Vector3(-1, 0, 2.05), 180, 1, shell)
	model(KF + "wall.fbx", "WallFrontRight", Vector3(1, 0, 2.05), 180, 1, shell)
	var fl := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(6.0, 5.4)
	fl.mesh = pm
	var f: Dictionary = pal["floor"]
	fl.material_override = shader_mat(
		"res://view/shaders/floor.gdshader",
		{
			"col_a": col(f["col_a"]),
			"col_b": col(f["col_b"]),
			"gap_col": col(f["gap_col"]),
			"rough": 0.5
		}
	)
	fl.position = Vector3(0.8, 0, -0.4)
	add(fl, shell, "Floor")
	var ceiling := box("Ceiling", Vector3(4.4, 0.05, 4.4), Vector3(0, 2.6, 0), "ceiling", shell)
	ceiling.layers = 2  # room-only: the hall lamp skips it (light_cull_mask)
	# the hall behind the doorway: warm light and the neighbour
	box("HallWallFar", Vector3(0.05, 2.6, 3.4), Vector3(3.5, 1.3, -1.0), "hall", shell)
	box("HallWallLeft", Vector3(1.5, 2.6, 0.05), Vector3(2.8, 1.3, -2.7), "hall", shell)
	box("HallWallRight", Vector3(1.5, 2.6, 0.05), Vector3(2.8, 1.3, 0.7), "hall", shell)
	box("HallCeiling", Vector3(1.6, 0.05, 3.4), Vector3(2.8, 2.6, -1.0), "ceiling", shell)
	model(KF + "coatRackStanding.fbx", "CoatRack", Vector3(3.2, 0, -2.25), 20, 1, shell)
	box("HallLampShade", Vector3(0.26, 0.1, 0.26), Vector3(2.75, 2.52, -1.0), "lamp_shade", shell)
	# outside: the night city (tools/build_city.gd), the street 8 floors below the window
	var city: Node3D = load("res://scenes/city/night_city.tscn").instantiate()
	var city_cfg: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string("res://data/city.json")
	)
	var vo: Array = city_cfg["view_offset"]
	city.position = Vector3(vo[0], vo[1], vo[2])
	add(city, shell, "City")
	# collisions of the shell
	var body := StaticBody3D.new()
	add(body, shell, "Solid")
	solid("Floor", Vector3(6.0, 0.2, 5.4), Vector3(0.8, -0.1, -0.4), body)
	solid("Left", Vector3(0.2, 3.0, 4.4), Vector3(-2.1, 1.5, 0), body)
	solid("Back", Vector3(4.4, 3.0, 0.2), Vector3(0, 1.5, -2.1), body)
	solid("Front", Vector3(4.4, 3.0, 0.2), Vector3(0, 1.5, 2.1), body)
	solid("RightBack", Vector3(0.2, 3.0, 0.77), Vector3(2.1, 1.5, -1.815), body)
	solid("RightFront", Vector3(0.2, 3.0, 2.77), Vector3(2.1, 1.5, 0.815), body)
	solid("HallFar", Vector3(0.2, 3.0, 3.4), Vector3(3.6, 1.5, -1.0), body)
	solid("HallLeft", Vector3(1.6, 3.0, 0.2), Vector3(2.8, 1.5, -2.8), body)
	solid("HallRight", Vector3(1.6, 3.0, 0.2), Vector3(2.8, 1.5, 0.8), body)


func _window_wall(parent: Node, x0: float, x1: float, z: float) -> void:
	var ox0 := -1.80
	var ox1 := -0.20
	var oy0 := 0.98
	var oy1 := 2.22
	var t := 0.1
	var h := 2.58
	var cx := (x0 + x1) * 0.5
	var ocx := (ox0 + ox1) * 0.5
	var g := group("WindowWall", Vector3.ZERO, 0, parent)
	box("Below", Vector3(x1 - x0, oy0, t), Vector3(cx, oy0 * 0.5, z), "wall", g)
	box("Above", Vector3(x1 - x0, h - oy1, t), Vector3(cx, (oy1 + h) * 0.5, z), "wall", g)
	box(
		"Left",
		Vector3(ox0 - x0, oy1 - oy0, t),
		Vector3((x0 + ox0) * 0.5, (oy0 + oy1) * 0.5, z),
		"wall",
		g
	)
	box(
		"Right",
		Vector3(x1 - ox1, oy1 - oy0, t),
		Vector3((ox1 + x1) * 0.5, (oy0 + oy1) * 0.5, z),
		"wall",
		g
	)
	box("Baseboard", Vector3(x1 - x0, 0.09, 0.02), Vector3(cx, 0.045, z + 0.06), "trim", g)
	var fw := 0.055
	var fd := 0.09
	box("FrameTop", Vector3(ox1 - ox0, fw, fd), Vector3(ocx, oy1 - fw * 0.5, z), "frame", g)
	box("FrameBottom", Vector3(ox1 - ox0, fw, fd), Vector3(ocx, oy0 + fw * 0.5, z), "frame", g)
	box(
		"FrameLeft",
		Vector3(fw, oy1 - oy0, fd),
		Vector3(ox0 + fw * 0.5, (oy0 + oy1) * 0.5, z),
		"frame",
		g
	)
	box(
		"FrameRight",
		Vector3(fw, oy1 - oy0, fd),
		Vector3(ox1 - fw * 0.5, (oy0 + oy1) * 0.5, z),
		"frame",
		g
	)
	box(
		"Mullion",
		Vector3(fw * 0.8, oy1 - oy0, fd * 0.8),
		Vector3(ocx, (oy0 + oy1) * 0.5, z),
		"frame",
		g
	)
	box(
		"Transom",
		Vector3(ox1 - ox0, fw * 0.8, fd * 0.8),
		Vector3(ocx, oy0 + (oy1 - oy0) * 0.72, z),
		"frame",
		g
	)
	box(
		"Sill",
		Vector3(ox1 - ox0 + 0.18, 0.035, 0.24),
		Vector3(ocx, oy0 - 0.0175, z + 0.09),
		"sill",
		g
	)
	quad(
		"Glass",
		Vector2(ox1 - ox0, oy1 - oy0),
		Vector3(ocx, (oy0 + oy1) * 0.5, z - 0.01),
		mat("glass"),
		g
	)


func build_furniture() -> void:
	var p := group("Furniture")
	model(QF + "Desk.fbx", "Desk", Vector3(-1.0, 0, -1.615), 0, 1, p)
	# centred behind the monitor, facing the desk (the model faces +z)
	model(QF + "OfficeChair.fbx", "Chair", Vector3(-0.85, 0, -0.92), 180, 1, p)
	model(KK + "cactus_medium_A.gltf", "Plant", Vector3(0.18, 0, -1.74), 15, 1, p)
	# pushed towards the front wall: free floor in front of the desk
	model(KK + "bed_single_A.gltf", "Bed", Vector3(-1.42, 0, 0.85), 0, 1, p)
	model(KF + "rugRectangle.fbx", "Rug", Vector3(0.45, 0.002, 0.35), 90, 1, p)
	# the landlord's old bookcase in the back-right corner: the books are part of the model
	var bc := group("Bookcase", Vector3(1.25, 0, -1.815), 0, p)
	model(QF + "Bookcase_Books.fbx", "Frame", Vector3.ZERO, 0, 1, bc)
	var bc_top := 3.185 * 0.55  # the flat top behind the crest (probed from the mesh)
	model(KF + "cardboardBoxClosed.fbx", "TopBox", Vector3(0.2, bc_top, -0.02), 8, 0.55, bc)
	model(KK + "cactus_small_B.gltf", "TopCactus", Vector3(-0.3, bc_top, 0.02), 30, 1, bc)
	# a wall shelf over the bed, with its own books and frame
	model(KK + "shelf_B_small_decorated.gltf", "WallShelf", Vector3(-1.84, 1.3, 0.2), 90, 1, p)
	# moving boxes: he has just moved in (the closed box's top flap is at 0.48 m)
	model(KF + "cardboardBoxClosed.fbx", "Box1", Vector3(1.55, 0, 0.45), -12, 0.8, p)
	model(KF + "cardboardBoxClosed.fbx", "Box2", Vector3(1.5, 0.48 * 0.8, 0.5), 9, 0.65, p)
	model(KF + "cardboardBoxOpen.fbx", "Box3", Vector3(1.45, 0, 1.15), 70, 0.7, p)


func build_desk() -> void:
	var d := group("Desk")
	# monitor from primitives: the screen size is exact for the IDE
	var mon := group("Monitor", Vector3(-0.85, TOP, -1.80), 0, d)
	box("Stand", Vector3(0.24, 0.012, 0.17), Vector3(0, 0.006, 0), "tech", mon)
	box("Neck", Vector3(0.045, 0.24, 0.03), Vector3(0, 0.13, -0.035), "tech", mon)
	box("Body", Vector3(0.64, 0.38, 0.03), Vector3(0, 0.33, -0.012), "tech", mon)
	quad(
		"Screen",
		Vector2(0.605, 0.345),
		Vector3(0, 0.335, 0.0045),
		shader_mat(
			"res://view/shaders/screen.gdshader", {"energy": 2.4, "seed": 1.0, "line_time": 2.4}
		),
		mon
	)
	_note(mon, "Note1", Vector3(0.352, 0.462, 0.006), -8, "note1", "аренда\nдо 25-го")
	_note(mon, "Note2", Vector3(0.358, 0.392, 0.006), 6, "note2", "позвонить\nмаме")
	_note(mon, "Note3", Vector3(-0.352, 0.2, 0.006), 4, "note3", "не лезть\nв прод!")
	model(KF + "computerKeyboard.fbx", "Keyboard", Vector3(-0.85, TOP, -1.45), 0, 1, d)
	model(KF + "computerMouse.fbx", "Mouse", Vector3(-0.52, TOP, -1.42), 0, 1, d)
	# the old laptop that says "Hello, World!"
	var lap := group("Laptop", Vector3(-1.42, TOP, -1.52), 22, d)
	box("Base", Vector3(0.34, 0.016, 0.235), Vector3(0, 0.008, 0), "laptop", lap)
	box("Keys", Vector3(0.3, 0.003, 0.1), Vector3(0, 0.017, -0.035), "tech_key", lap)
	var hinge := group("Hinge", Vector3(0, 0.016, -0.1175), 0, lap)
	hinge.rotation_degrees.x = -16
	box("Lid", Vector3(0.34, 0.23, 0.009), Vector3(0, 0.115, 0), "laptop", hinge)
	quad(
		"Screen",
		Vector2(0.31, 0.2),
		Vector3(0, 0.118, 0.0055),
		shader_mat(
			"res://view/shaders/screen.gdshader",
			{"energy": 1.8, "seed": 7.0, "line_time": 0.0, "cursor_row": 4.0}
		),
		hinge
	)
	model(KK + "lamp_table.gltf", "Lamp", Vector3(-1.6, TOP, -1.83), 0, 1, d)
	# the mug, still steaming
	var mug := group("Mug", Vector3(-0.42, TOP, -1.62), 0, d)
	var cm := CylinderMesh.new()
	cm.top_radius = 0.042
	cm.bottom_radius = 0.038
	cm.height = 0.1
	cm.radial_segments = 20
	var cup := MeshInstance3D.new()
	cup.mesh = cm
	cup.material_override = mat("mug")
	cup.position.y = 0.05
	add(cup, mug, "Cup")
	var tm := TorusMesh.new()
	tm.inner_radius = 0.018
	tm.outer_radius = 0.03
	var handle := MeshInstance3D.new()
	handle.mesh = tm
	handle.material_override = mat("mug")
	handle.position = Vector3(0.045, 0.05, 0)
	handle.rotation_degrees.x = 90
	add(handle, mug, "Handle")
	var steam := _steam()
	steam.position = Vector3(0, 0.1, 0)
	add(steam, mug, "Steam")
	box(
		"Papers",
		Vector3(0.21, 0.02, 0.29),
		Vector3(-0.36, TOP + 0.01, -1.43),
		"white",
		d,
		Vector3(0, 12, 0)
	)


func _note(parent: Node3D, nm: String, pos: Vector3, rz: float, key: String, txt: String) -> void:
	var q := quad(nm, Vector2(0.06, 0.06), pos, mat(key), parent, Vector3(0, 0, rz))
	var l := label3d(
		"Text",
		txt,
		Vector3(0, 0, 0.0012),
		"res://assets/fonts/Nunito-800.ttf",
		48,
		0.00018,
		col("#3a2c4a"),
		q
	)
	l.line_spacing = -6


func _steam() -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = 14
	p.lifetime = 2.6
	p.preprocess = 3.0
	p.visibility_aabb = AABB(Vector3(-0.15, -0.05, -0.15), Vector3(0.3, 0.5, 0.3))
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var pm := ParticleProcessMaterial.new()
	pm.direction = Vector3.UP
	pm.spread = 10.0
	pm.initial_velocity_min = 0.04
	pm.initial_velocity_max = 0.07
	pm.gravity = Vector3(0, 0.012, 0)
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 0.018
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 0.4
	pm.turbulence_noise_scale = 2.0
	pm.turbulence_influence_min = 0.02
	pm.turbulence_influence_max = 0.05
	var sc := Curve.new()
	sc.add_point(Vector2(0, 0.5))
	sc.add_point(Vector2(1, 1.6))
	var sct := CurveTexture.new()
	sct.curve = sc
	pm.scale_curve = sct
	var ramp := Gradient.new()
	ramp.set_color(0, Color(1, 1, 1, 0))
	ramp.add_point(0.25, Color(1, 1, 1, 1))
	ramp.set_color(ramp.get_point_count() - 1, Color(1, 1, 1, 0))
	var rt := GradientTexture1D.new()
	rt.gradient = ramp
	pm.color_ramp = rt
	p.process_material = pm
	var puff := Gradient.new()
	puff.set_color(0, Color(1, 1, 1, 1))
	puff.set_color(1, Color(1, 1, 1, 0))
	var tex := GradientTexture2D.new()
	tex.gradient = puff
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(0.5, 0.0)
	tex.width = 64
	tex.height = 64
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = tex
	m.albedo_color = Color(0.95, 0.92, 1.0, 0.5)
	var qm := QuadMesh.new()
	qm.size = Vector2(0.09, 0.09)
	qm.material = m
	p.draw_pass_1 = qm
	return p


func build_decor() -> void:
	var d := group("Decor")
	# poster above the bed
	var pst := group("Poster", Vector3(-1.985, 1.6, 1.2), 90, d)
	box("Paper", Vector3(0.56, 0.76, 0.012), Vector3.ZERO, "poster_a", pst)
	box("Band", Vector3(0.44, 0.3, 0.004), Vector3(0, -0.16, 0.008), "poster_b", pst)
	var ink := col(pal["colors"]["poster_ink"])
	label3d(
		"Brackets",
		"</>",
		Vector3(0, 0.14, 0.012),
		"res://assets/fonts/Nunito-900.ttf",
		160,
		0.0012,
		ink,
		pst
	)
	label3d(
		"Hello",
		"HELLO,\nWORLD!",
		Vector3(0, -0.16, 0.014),
		"res://assets/fonts/Nunito-900.ttf",
		64,
		0.0012,
		ink,
		pst
	)
	# wall calendar: the 25th (rent) is circled
	var cal := group("Calendar", Vector3(1.985, 1.5, 0.02), -90, d)
	box("Sheet", Vector3(0.3, 0.42, 0.008), Vector3.ZERO, "white", cal)
	box("Header", Vector3(0.3, 0.1, 0.01), Vector3(0, 0.16, 0.002), "poster_a", cal)
	label3d(
		"Month",
		"ДЕКАБРЬ",
		Vector3(0, 0.158, 0.0085),
		"res://assets/fonts/Nunito-900.ttf",
		48,
		0.0008,
		col("#ece3d6"),
		cal
	)
	var days := ""
	for i in 31:
		days += ("%2d" % (i + 1)) + ("\n" if i % 7 == 6 else " ")
	var mono: Font = load("res://assets/fonts/JetBrainsMono-Bold.ttf")
	var px := 0.00052
	var adv := mono.get_char_size("0".unicode_at(0), 32).x * px
	var line_h := (mono.get_height(32) + 4) * px
	var grid := label3d(
		"Days",
		days,
		Vector3(-10.0 * adv, -0.05, 0.0045),
		"res://assets/fonts/JetBrainsMono-Bold.ttf",
		32,
		px,
		col("#3a2c4a"),
		cal
	)
	grid.line_spacing = 4
	grid.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	# the 25th: row 4 of 5, columns 9-10 of 20 -> the middle of the row
	label3d(
		"Ring",
		"○",
		Vector3(0.0, -0.05 - line_h, 0.005),
		"res://assets/fonts/JetBrainsMono-Bold.ttf",
		58,
		px,
		col(pal["colors"]["poster_a"]),
		cal
	)
	# fairy lights over the window
	var fl := group("FairyLights", Vector3.ZERO, 0, d)
	var bulb_mat := shader_mat(
		"res://view/shaders/fairy_bulb.gdshader",
		{"color": col(pal["emissive"]["bulb"]["color"]), "energy": 4.0}
	)
	var sm := SphereMesh.new()
	sm.radius = 0.018
	sm.height = 0.036
	sm.radial_segments = 8
	sm.rings = 4
	var n := 13
	for i in n:
		var t := float(i) / float(n - 1)
		var b := MeshInstance3D.new()
		b.mesh = sm
		b.material_override = bulb_mat
		b.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		b.position = Vector3(
			lerpf(-1.92, -0.08, t),
			2.36 - 0.14 * (1.0 - pow(2.0 * t - 1.0, 2.0)) + 0.02 * sin(t * 40.0),
			-1.95
		)
		add(b, fl, "Bulb%d" % i)


func build_people() -> void:
	var p := group("People")
	var palych := model(QP + "Male_LongSleeve.fbx", "Palych", Vector3(2.32, 0, -1.02), -90, 1, p)
	palych.set_script(load("res://view/npc.gd"))


func build_lights() -> void:
	var l := group("Lights")
	omni("DeskLamp", Vector3(-1.56, TOP + 0.22, -1.72), "#ffad5e", 1.3, 3.2, true, l)
	omni("MonitorGlow", Vector3(-0.85, TOP + 0.33, -1.45), "#6fa6ff", 1.1, 2.2, false, l)
	omni("LaptopGlow", Vector3(-1.38, TOP + 0.16, -1.48), "#8fb6ff", 0.35, 1.0, false, l)
	omni("FairyA", Vector3(-1.4, 2.3, -1.85), "#ffb870", 0.6, 2.2, false, l)
	omni("FairyB", Vector3(-0.6, 2.3, -1.85), "#ffb870", 0.6, 2.2, false, l)
	var hall := omni("HallLamp", Vector3(2.75, 2.35, -1.0), "#ffb262", 3.0, 4.2, true, l)
	hall.light_cull_mask = 0xFFFFF & ~2
	omni("VisitorFill", Vector3(1.55, 1.75, -0.75), "#ffb878", 0.35, 1.3, false, l)
	var moon := DirectionalLight3D.new()
	moon.transform = Transform3D(
		Basis.looking_at(Vector3(0.35, -0.55, 1.0).normalized(), Vector3.UP), Vector3.ZERO
	)
	moon.light_color = col("#8094ff")
	moon.light_energy = 0.45
	add(moon, l, "Moon")


func build_player() -> void:
	var pl := CharacterBody3D.new()
	pl.set_script(load("res://view/player.gd"))
	pl.position = Vector3(-0.1, 0, 1.7)
	add(pl, null, "Player")
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.25
	cap.height = 1.7
	cs.shape = cap
	cs.position = Vector3(0, 0.85, 0)
	add(cs, pl, "Shape")
	var cam := Camera3D.new()
	cam.position = Vector3(0, 1.6, 0)
	cam.fov = 62.0
	cam.near = 0.05
	cam.current = true
	add(cam, pl, "Camera3D")
	var ink := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(2, 2)
	qm.material = shader_mat("res://view/shaders/outline.gdshader", {"line_color": col("#29214d")})
	ink.mesh = qm
	ink.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ink.extra_cull_margin = 16384.0
	ink.set_script(load("res://view/outline_pass.gd"))
	add(ink, cam, "Outline")
	# face the desk and the window from the door side (the art bible's room frame)
	var d := Vector3(0.42, 1.0, -1.8) - (pl.position + cam.position)
	pl.rotation.y = atan2(-d.x, -d.z)
	cam.rotation.x = atan2(d.y, Vector2(d.x, d.z).length())


func build_ui() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(1280, 730)
	vp.disable_3d = true
	vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	add(vp, null, "IdeViewport")
	var ide := Control.new()
	ide.set_script(load("res://ui/ide/ide_screen.gd"))
	add(ide, vp, "Ide")
	var ui := CanvasLayer.new()
	add(ui, null, "UI")
	var hud := Control.new()
	hud.set_anchors_preset(Control.PRESET_FULL_RECT)
	hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud.set_script(load("res://ui/hud_mock.gd"))
	add(hud, ui, "Hud")
	var touch := Control.new()
	touch.set_anchors_preset(Control.PRESET_FULL_RECT)
	touch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	touch.set_script(load("res://ui/touch_controls.gd"))
	add(touch, ui, "Touch")
	var code := Control.new()
	code.set_script(load("res://ui/code_session/code_session_ui.gd"))
	code.set_anchors_preset(Control.PRESET_FULL_RECT)
	add(code, ui, "CodeSession")
	var info := Label.new()
	info.set_script(load("res://ui/debug_overlay.gd"))
	info.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	info.position = Vector2(-300, -26)
	info.size = Vector2(600, 22)
	info.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	info.add_theme_color_override("font_color", Color("8f9ad0"))
	info.add_theme_font_override("font", load("res://assets/fonts/JetBrainsMono-Regular.ttf"))
	info.add_theme_font_size_override("font_size", 14)
	add(info, ui, "Info")
