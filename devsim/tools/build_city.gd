extends SceneTree
## Builds scenes/city/night_city.tscn: the night city seen from the hero's window.
## Near rows: KayKit City houses merged into one mesh, every window pane gets its own light
## (vertex colour). Far: procedural panel blocks and towers, a bridge with car lights, sky.
## Tuning in data/city.json. Run from devsim/: godot --headless --path . -s tools/build_city.gd

const OUT := "res://scenes/city/night_city.tscn"
const MESH_DIR := "res://scenes/city/"
const KC := "res://assets/kaykit_city/"
const HOUSES := ["A", "B", "C", "D", "E", "F", "G", "H"]
# the window-glass cell of the KayKit City atlas (UV), found by sampling the buildings
const GLASS_MIN := Vector2(0.25, 0.25)
const GLASS_MAX := Vector2(0.375, 0.5)
const PANE_MAX := 3.4  # m: a glass piece bigger than this is a wall in the glass colour
const DARK_UV := Vector2(0.44, 0.12)  # a plain dark grey cell for kerbs and pavements

var cfg: Dictionary
var rng := RandomNumberGenerator.new()
var top: Node3D
var _aabbs := {}


func _initialize() -> void:
	cfg = JSON.parse_string(FileAccess.get_file_as_string("res://data/city.json"))
	rng.seed = int(cfg["seed"])
	top = Node3D.new()
	top.name = "NightCity"
	top.set_script(load("res://view/night_city.gd"))
	var col: Dictionary = cfg["colors"]
	var kk := _kaykit_material(col)
	var near := _acc()
	_build_rows(near)
	_build_street(near)
	_mesh_node("Near", _commit(near, "near"), kk)
	var far := _acc()
	_build_blocks(far)
	_build_bridge(far)
	_mesh_node("Blocks", _commit(far, "blocks"), _blocks_material(col))
	_build_traffic(col)
	_build_cars(kk)
	_build_sky(col)
	var ps := PackedScene.new()
	var err := ps.pack(top)
	if err == OK:
		err = ResourceSaver.save(ps, OUT)
	print("build_city: %s -> %s" % [OUT, error_string(err)])
	top.free()
	quit(0 if err == OK else 1)


# ------------------------------------------------------------------ mesh accumulation
func _acc() -> Dictionary:
	return {
		"v": PackedVector3Array(),
		"n": PackedVector3Array(),
		"uv": PackedVector2Array(),
		"c": PackedColorArray(),
		"i": PackedInt32Array()
	}


func _commit(a: Dictionary, nm: String) -> ArrayMesh:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = a["v"]
	arr[Mesh.ARRAY_NORMAL] = a["n"]
	arr[Mesh.ARRAY_TEX_UV] = a["uv"]
	arr[Mesh.ARRAY_COLOR] = a["c"]
	arr[Mesh.ARRAY_INDEX] = a["i"]
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var path := MESH_DIR + nm + ".res"
	ResourceSaver.save(m, path, ResourceSaver.FLAG_COMPRESS)
	print("  %s: %d verts, %d tris" % [nm, a["v"].size(), a["i"].size() / 3])
	return load(path)


func _mesh_node(nm: String, mesh: Mesh, m: Material, parent: Node = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.name = nm
	mi.mesh = mesh
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	(parent if parent else top).add_child(mi, true)
	mi.owner = top
	return mi


func _to_root(n: Node, root: Node) -> Transform3D:
	var t := Transform3D.IDENTITY
	while n != root and n is Node3D:
		t = (n as Node3D).transform * t
		n = n.get_parent()
	return t


func _aabb(path: String) -> AABB:
	if not _aabbs.has(path):
		var n: Node3D = load(path).instantiate()
		var box := AABB()
		var first := true
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			var a := _to_root(mi, n) * mi.get_aabb()
			box = a if first else box.merge(a)
			first = false
		n.free()
		_aabbs[path] = box
	return _aabbs[path]


## Appends a pack model; glass panes get a light each (union of glass triangles that share
## vertices = one pane).
func _merge(a: Dictionary, path: String, xf: Transform3D) -> void:
	var n: Node3D = load(path).instantiate()
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var t := xf * _to_root(mi, n)
		for si in mi.mesh.get_surface_count():
			var arr := mi.mesh.surface_get_arrays(si)
			var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
			var nr: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
			var uv: PackedVector2Array = arr[Mesh.ARRAY_TEX_UV]
			var idx: PackedInt32Array = arr[Mesh.ARRAY_INDEX]
			if idx.is_empty():
				idx.resize(v.size())
				for k in v.size():
					idx[k] = k
			var parent := PackedInt32Array()
			parent.resize(v.size())
			for k in v.size():
				parent[k] = -1
			for k in range(0, idx.size(), 3):
				var c := (uv[idx[k]] + uv[idx[k + 1]] + uv[idx[k + 2]]) / 3.0
				if (
					c.x >= GLASS_MIN.x
					and c.x < GLASS_MAX.x
					and c.y >= GLASS_MIN.y
					and c.y < GLASS_MAX.y
				):
					for j in 3:
						if parent[idx[k + j]] == -1:
							parent[idx[k + j]] = idx[k + j]
					_union(parent, idx[k], idx[k + 1])
					_union(parent, idx[k], idx[k + 2])
			# the glass colour also paints whole blue walls: a pane is a small piece only
			var ext := {}
			for k in v.size():
				if parent[k] != -1:
					var r := _find(parent, k)
					var p := t * v[k]
					ext[r] = AABB(p, Vector3.ZERO) if not ext.has(r) else (ext[r] as AABB).expand(p)
			# panes of one window (split by a thin mullion) light up together
			var roots := ext.keys()
			for i in roots.size():
				var bi: AABB = ext[roots[i]]
				if bi.get_longest_axis_size() > PANE_MAX:
					continue
				for j in range(i + 1, roots.size()):
					var bj: AABB = ext[roots[j]]
					if bj.get_longest_axis_size() <= PANE_MAX and bi.grow(0.25).intersects(bj):
						_union(parent, roots[i], roots[j])
			var lights := {}
			var base: int = (a["v"] as PackedVector3Array).size()
			for k in v.size():
				a["v"].append(t * v[k])
				a["n"].append((t.basis * nr[k]).normalized())
				a["uv"].append(uv[k])
				var pane := -1 if parent[k] == -1 else _pane_of(parent, k, ext)
				var root := -1 if pane == -1 else _find(parent, pane)
				if root == -1 or (ext[pane] as AABB).get_longest_axis_size() > PANE_MAX:
					a["c"].append(Color(0, 0, 0, 1))
				else:
					if not lights.has(root):
						lights[root] = _window_light()
					a["c"].append(lights[root])
			for k in idx:
				a["i"].append(base + k)
	n.free()


## The pane a glass vertex belongs to (its first root, before windows were grouped).
func _pane_of(parent: PackedInt32Array, k: int, ext: Dictionary) -> int:
	while not ext.has(k):
		k = parent[k]
	return k


func _window_light() -> Color:
	var lit := 0.0
	if rng.randf() < float(cfg["lit_share"]):
		lit = rng.randf_range(0.55, 1.0)
	var cold := 0.0
	var r := rng.randf()
	if r < float(cfg["tv_share"]):
		cold = 1.0
	elif r < float(cfg["cold_share"]):
		cold = rng.randf_range(0.5, 0.8)
	return Color(lit, cold, 1.0, rng.randf())


func _find(p: PackedInt32Array, k: int) -> int:
	while p[k] != k:
		p[k] = p[p[k]]
		k = p[k]
	return k


func _union(p: PackedInt32Array, x: int, y: int) -> void:
	var rx := _find(p, x)
	var ry := _find(p, y)
	if rx != ry:
		p[ry] = rx


## A box with UV in metres (u along each face, v = height above the street), one colour.
func _box(
	a: Dictionary,
	center: Vector3,
	size: Vector3,
	rot_y: float,
	c: Color,
	uv_fixed := Vector2(-1, -1)
) -> void:
	var b := Basis(Vector3.UP, deg_to_rad(rot_y))
	var h := size * 0.5
	var faces := [
		[Vector3(0, 0, 1), Vector3(1, 0, 0), size.x],
		[Vector3(0, 0, -1), Vector3(-1, 0, 0), size.x],
		[Vector3(1, 0, 0), Vector3(0, 0, -1), size.z],
		[Vector3(-1, 0, 0), Vector3(0, 0, 1), size.z],
		[Vector3(0, 1, 0), Vector3(1, 0, 0), size.x],
	]
	for f in faces:
		var nrm: Vector3 = f[0]
		var right: Vector3 = f[1]
		var up := Vector3.UP if nrm.y == 0.0 else Vector3(0, 0, -1)
		var ext_r := absf(right.dot(h))
		var ext_u := absf(up.dot(h))
		var mid := center + b * (nrm * absf(nrm.dot(h)))
		var base: int = (a["v"] as PackedVector3Array).size()
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var p := mid + b * (right * corner.x * ext_r + up * corner.y * ext_u)
			a["v"].append(p)
			a["n"].append(b * nrm)
			if uv_fixed.x >= 0.0:
				a["uv"].append(uv_fixed)
			elif nrm.y == 0.0:
				a["uv"].append(Vector2((corner.x * 0.5 + 0.5) * float(f[2]), p.y))
			else:
				a["uv"].append(Vector2(p.x, p.z))
			a["c"].append(c)
		# Godot's front faces are clockwise seen from outside
		a["i"].append_array([base, base + 2, base + 1, base, base + 3, base + 2])


# ------------------------------------------------------------------ near: KayKit
func _build_rows(a: Dictionary) -> void:
	for row: Dictionary in cfg["rows"]:
		var x: float = row["x_from"]
		while x < float(row["x_to"]):
			var path := KC + "building_%s_withoutBase.gltf" % HOUSES[rng.randi() % HOUSES.size()]
			var bb := _aabb(path)
			var cx := x + bb.size.x * 0.5
			var cz: float = float(row["z_front"]) - bb.end.z
			_merge(a, path, Transform3D(Basis.IDENTITY, Vector3(cx, float(row["lift"]), cz)))
			x += bb.size.x + rng.randf_range(row["gap"][0], row["gap"][1])


func _build_street(a: Dictionary) -> void:
	var st: Dictionary = cfg["street"]
	var road := KC + "road_straight.gltf"
	var w := _aabb(road).size.x
	var sink := 0.12 - _aabb(road).size.y  # the tile is a thick slab: keep its top at 12 cm
	var x := -90.0
	while x < 90.0:
		_merge(
			a, road, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x, sink, float(st["road_z"])))
		)
		x += w
	var road_half := w * 0.5
	var z0: float = float(st["road_z"]) + road_half
	var z1: float = float(st["road_z"]) - road_half
	var kerb := Color(0, 0, 0, 1)
	_box(a, Vector3(0, 0.08, z0 * 0.5), Vector3(180, 0.16, abs(z0)), 0, kerb, DARK_UV)
	_box(
		a,
		Vector3(0, 0.08, (z1 - 19.0) * 0.5),
		Vector3(180, 0.16, abs(z1 + 19.0) + 4.0),
		0,
		kerb,
		DARK_UV
	)
	# street lamps: the near row leans over the road from our side, the far row from theirs
	var lamp := KC + "streetlight.gltf"
	var bb := _aabb(lamp)
	var head := Vector3(bb.position.x + 0.25, bb.end.y - 0.3, 0)
	var sp: float = st["lamp_spacing"]
	for side in 2:
		var lz: float = st["lamp_z"][side]
		var b := Basis(Vector3.UP, deg_to_rad(-90.0 if side == 0 else 90.0))
		x = -88.0
		while x < 88.0:
			var xf := Transform3D(b, Vector3(x, 0.16, lz))
			_merge(a, lamp, xf)
			_box(a, xf * head, Vector3(0.7, 0.18, 0.4), 0, Color(0, 0, 2, 1), DARK_UV)
			x += sp


# ------------------------------------------------------------------ far: procedural
func _build_blocks(a: Dictionary) -> void:
	var bl: Dictionary = cfg["blocks"]
	var fh: float = bl["floor_h"]
	for band: Array in bl["bands"]:
		for i in int(band[5]):
			var floors := rng.randi_range(int(band[3]), int(band[4]))
			var hgt := floors * fh
			var slab := rng.randf() < 0.7
			var size := Vector3(rng.randf_range(30, 64), hgt, rng.randf_range(11, 14))
			if not slab:
				size = Vector3(rng.randf_range(16, 22), hgt, rng.randf_range(16, 22))
			var pos := Vector3(
				rng.randf_range(-band[2] * 0.5, band[2] * 0.5),
				hgt * 0.5,
				rng.randf_range(band[1], band[0])
			)
			var rot: float = [0.0, 0.0, 90.0, rng.randf_range(-30, 30)][rng.randi() % 4]
			var lit: float = clampf(
				float(cfg["lit_share"]) + rng.randf_range(-0.15, 0.12), 0.1, 0.8
			)
			_box(a, pos, size, rot, Color(rng.randf(), lit, 0.0, 1.0))
			if hgt > 55.0:
				_beacon(a, pos + Vector3(0, hgt * 0.5 + 1.0, 0))
	for t: Array in bl["towers"]:
		var hgt: float = float(t[2]) * 3.6
		var w := rng.randf_range(24, 34)
		var pos := Vector3(t[0], hgt * 0.5, t[1])
		var c := Color(rng.randf(), rng.randf_range(0.35, 0.6), 0.5, 1.0)
		_box(a, pos, Vector3(w, hgt, w * 0.8), rng.randf_range(-20, 20), c)
		_box(a, pos + Vector3(0, hgt * 0.5 + 6, 0), Vector3(w * 0.5, 12, w * 0.4), 0, c)
		_beacon(a, pos + Vector3(0, hgt * 0.5 + 14, 0))
	# the TV tower: a tapering shaft, a pod, a mast, beacons up the side
	var tv: Array = bl["tv_tower"]
	var plain := Color(0.5, 0.0, 1.0, 1.0)
	var h: float = tv[2]
	var p := Vector3(tv[0], 0, tv[1])
	for k in 6:
		var y0 := h * 0.12 * k
		var w0 := lerpf(16.0, 5.0, float(k) / 5.0)
		_box(a, p + Vector3(0, y0 + h * 0.06, 0), Vector3(w0, h * 0.12, w0), 45.0 * k, plain)
	_box(a, p + Vector3(0, h * 0.72, 0), Vector3(18, 10, 18), 45, Color(0.3, 0.7, 0.5, 1))
	_box(a, p + Vector3(0, h * 0.86, 0), Vector3(2.4, h * 0.28, 2.4), 0, plain)
	for k in 4:
		_beacon(a, p + Vector3(0, h * (0.5 + 0.17 * k), 0))
	# street lamps between the blocks: the orange carpet of a city seen from above
	var sl: Dictionary = bl["street_lamps"]
	var z: float = sl["z_from"]
	while z > float(sl["z_to"]):
		var x := -float(sl["x_span"]) * 0.5
		while x < float(sl["x_span"]) * 0.5:
			if rng.randf() < float(sl["keep"]):
				_beacon(a, Vector3(x + rng.randf_range(-4, 4), 7.0, z), true, 0.9)
			x += float(sl["lamp_every"])
		z -= float(sl["street_every"]) * rng.randf_range(0.7, 1.3)
	# the ground under the far city
	_box(a, Vector3(0, -0.6, -760), Vector3(3000, 1.0, 1480), 0, plain)


func _beacon(a: Dictionary, at: Vector3, sodium := false, size := 1.6) -> void:
	_box(a, at, Vector3.ONE * size, 0, Color(rng.randf(), 0, 1, 0.35 if sodium else 0.0))


func _build_bridge(a: Dictionary) -> void:
	var br: Dictionary = cfg["bridge"]
	var z: float = br["z"]
	var y: float = br["y"]
	var plain := Color(0.5, 0.0, 1.0, 1.0)
	_box(a, Vector3(0, y - 0.6, z), Vector3(br["length"], 1.2, 13), 0, plain)
	var x := -float(br["length"]) * 0.5
	while x < float(br["length"]) * 0.5:
		_box(a, Vector3(x, (y - 1.2) * 0.5, z), Vector3(2.5, y - 1.2, 3), 0, plain)
		_beacon(a, Vector3(x + 15.0, y + 5.0, z + 6.0), true)
		x += 30.0


func _build_traffic(col: Dictionary) -> void:
	var br: Dictionary = cfg["bridge"]
	var qm := PlaneMesh.new()
	qm.size = Vector2(br["length"], 11)
	var m := ShaderMaterial.new()
	m.shader = load("res://view/shaders/city_traffic.gdshader")
	m.set_shader_parameter("length_m", float(br["length"]))
	m.set_shader_parameter("fog_color", Color(col["fog"]))
	m.set_shader_parameter("fog_far", float(cfg["fog"][1]))
	var mi := _mesh_node("Traffic", qm, m)
	mi.position = Vector3(0, float(br["y"]) + 0.15, float(br["z"]))


func _build_cars(m: Material) -> void:
	var st: Dictionary = cfg["street"]
	var cars := Node3D.new()
	cars.name = "Cars"
	top.add_child(cars)
	cars.owner = top
	var kinds := ["car_sedan", "car_taxi", "car_hatchback", "car_stationwagon"]
	for i in int(st["cars"]):
		var path: String = KC + kinds[i % kinds.size()] + ".gltf"
		var a := _acc()
		var k: float = st["car_scale"]  # the pack's cars are chunky: 6 m long at the city scale
		_merge(a, path, Transform3D(Basis.from_scale(Vector3.ONE * k), Vector3.ZERO))
		var bb := _aabb(path)
		for s in 2:
			for front in 2:
				var z := (bb.end.z if front == 1 else bb.position.z) * k
				var at := Vector3((s - 0.5) * bb.size.x * 0.6 * k, bb.size.y * 0.33 * k, z)
				var c := Color(0.5 if front == 1 else 1.0, 0, 2, 1)
				_box(a, at, Vector3(0.42, 0.2, 0.08), 0, c, DARK_UV)
		var mi := _mesh_node("Car%d" % i, _commit(a, "car_%d" % i), m, cars)
		var lane := i % 2
		mi.position = Vector3(
			rng.randf_range(-80, 80), 0.0, float(st["road_z"]) + (2.2 if lane == 0 else -2.2)
		)
		mi.rotation.y = PI * 0.5 if lane == 0 else -PI * 0.5
		mi.set_meta("speed", rng.randf_range(st["car_speed"][0], st["car_speed"][1]))


func _build_sky(col: Dictionary) -> void:
	var sm := SphereMesh.new()
	sm.radius = 1400.0
	sm.height = 2800.0
	sm.radial_segments = 32
	sm.rings = 16
	var m := ShaderMaterial.new()
	m.shader = load("res://view/shaders/city_sky.gdshader")
	m.set_shader_parameter("zenith", Color(col["sky_zenith"]))
	m.set_shader_parameter("mid", Color(col["sky_mid"]))
	m.set_shader_parameter("horizon", Color(col["sky_horizon"]))
	m.set_shader_parameter("moon_dir", Vector3(-0.45, 0.2, -1.0))
	var mi := _mesh_node("Sky", sm, m)
	var vo: Array = cfg["view_offset"]
	mi.position = -Vector3(vo[0], vo[1], vo[2])


# ------------------------------------------------------------------ materials
func _kaykit_material(col: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://view/shaders/city_kaykit.gdshader")
	m.set_shader_parameter("atlas", load(KC + "citybits_texture.png"))
	_common(m, col)
	var st: Dictionary = cfg["street"]
	m.set_shader_parameter("lamp", Color(col["lamp"]))
	m.set_shader_parameter("lamp_spacing", float(st["lamp_spacing"]))
	m.set_shader_parameter("lamp_z1", float(st["lamp_z"][0]))
	m.set_shader_parameter("lamp_z2", float(st["lamp_z"][1]))
	return m


func _blocks_material(col: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://view/shaders/city_blocks.gdshader")
	_common(m, col)
	m.set_shader_parameter("panel", Color(col["panel"]))
	m.set_shader_parameter("tower", Color(col["tower"]))
	return m


func _common(m: ShaderMaterial, col: Dictionary) -> void:
	m.set_shader_parameter("fog_near", float(cfg["fog"][0]))
	m.set_shader_parameter("fog_far", float(cfg["fog"][1]))
	m.set_shader_parameter("night", Color(col["night"]))
	m.set_shader_parameter("warm", Color(col["warm"]))
	m.set_shader_parameter("cold", Color(col["cold"]))
	m.set_shader_parameter("fog_color", Color(col["fog"]))
