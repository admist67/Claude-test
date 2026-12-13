class_name Track extends Node3D
## Builds the circuit from data/track.json: road, curbs, start line, barriers with
## collision, scenery from the Kenney Racing Kit. Also answers "where on the track am I".

const STEP := 2.0            # spacing of centerline samples, m
const PROP_SCALE := 9.0      # Kenney Racing Kit is 1 unit = 1 road tile

var width := 14.0
var half := 7.0
var length := 0.0
var pts := PackedVector3Array()      # centerline samples, STEP apart
var tans := PackedVector3Array()     # unit tangents
var rights := PackedVector3Array()   # unit right vectors (driver's right)
var curv := PackedFloat32Array()     # |curvature| 1/m, smoothed
var turn := PackedFloat32Array()     # signed curvature (+ = turns right)
var runoff := PackedFloat32Array()   # distance from road edge to barrier, per sample
var _grid := {}                      # cell -> sample indices, for proximity checks
const CELL := 24.0

var _mesh_cache := {}
var _rng := RandomNumberGenerator.new()


func build() -> void:
	_rng.seed = 2026
	var data := Game.load_json("res://data/track.json")
	width = data.get("width", 14.0)
	half = width * 0.5
	_make_centerline(data.points)
	_build_ground()
	_build_road()
	_build_curbs()
	_build_start_line()
	_build_barriers()
	_build_scenery()


# ---------------------------------------------------------------- centerline

func _make_centerline(points: Array) -> void:
	var p := []
	for q in points:
		p.append(Vector3(q[0], 0, q[1]))
	var dense := []
	var n := p.size()
	for i in n:
		var p0: Vector3 = p[(i - 1 + n) % n]
		var p1: Vector3 = p[i]
		var p2: Vector3 = p[(i + 1) % n]
		var p3: Vector3 = p[(i + 2) % n]
		for k in 30:
			var t := k / 30.0
			var t2 := t * t
			var t3 := t2 * t
			dense.append(0.5 * ((2.0 * p1) + (-p0 + p2) * t + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * t2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * t3))
	# resample uniformly by arc length
	var cum: Array[float] = [0.0]
	for i in range(1, dense.size() + 1):
		cum.append(cum[i - 1] + (dense[i % dense.size()] - dense[i - 1]).length())
	length = cum[cum.size() - 1]
	var count := int(round(length / STEP))
	var seg := 0
	for k in count:
		var d := k * length / count
		while cum[seg + 1] < d:
			seg += 1
		var a: Vector3 = dense[seg]
		var b: Vector3 = dense[(seg + 1) % dense.size()]
		var f: float = (d - cum[seg]) / max(cum[seg + 1] - cum[seg], 0.0001)
		pts.append(a.lerp(b, f))
	var m := pts.size()
	for i in m:
		var t := (pts[(i + 1) % m] - pts[(i - 1 + m) % m]).normalized()
		tans.append(t)
		rights.append(Vector3(-t.z, 0, t.x))
	# signed curvature: positive when the road bends to the driver's right
	var raw := PackedFloat32Array()
	raw.resize(m)
	for i in m:
		var t0 := tans[(i - 1 + m) % m]
		var t1 := tans[(i + 1) % m]
		var cross := t0.x * t1.z - t0.z * t1.x
		raw[i] = asin(clamp(cross, -1.0, 1.0)) / (2.0 * STEP)
	turn.resize(m)
	curv.resize(m)
	for i in m:
		var s := 0.0
		for j in range(-3, 4):
			s += raw[(i + j + m) % m]
		turn[i] = s / 7.0
		curv[i] = abs(turn[i])
	runoff.resize(m)
	for i in m:
		var c := 0.0
		for j in range(-12, 13):
			c = max(c, curv[(i + j + m) % m])
		runoff[i] = lerp(4.0, 9.0, clamp(c / 0.04, 0.0, 1.0))
	for i in m:
		var key := _cell(pts[i])
		if not _grid.has(key):
			_grid[key] = []
		_grid[key].append(i)


func _cell(p: Vector3) -> Vector2i:
	return Vector2i(int(floor(p.x / CELL)), int(floor(p.z / CELL)))


func count() -> int:
	return pts.size()


func wrap_d(d: float) -> float:
	return fposmod(d, length)


func index_at(d: float) -> int:
	return int(wrap_d(d) / length * pts.size()) % pts.size()


func sample(d: float) -> Vector3:
	var m := pts.size()
	var x := wrap_d(d) / length * m
	var i := int(x) % m
	return pts[i].lerp(pts[(i + 1) % m], x - floor(x))


func right_at(d: float) -> Vector3:
	return rights[index_at(d)]


func tangent_at(d: float) -> Vector3:
	return tans[index_at(d)]


## Distance from p to the nearest road centerline sample (any part of the track).
func dist_to_track(p: Vector3) -> float:
	var c := _cell(p)
	var best := INF
	for dx in range(-1, 2):
		for dz in range(-1, 2):
			var key := Vector2i(c.x + dx, c.y + dz)
			if _grid.has(key):
				for i in _grid[key]:
					best = min(best, (pts[i] - p).length())
	return best


## Local search around a hint index. Returns the nearest sample index.
func closest_index(p: Vector3, hint: int, radius: int = 14) -> int:
	var m := pts.size()
	if hint < 0:
		var best := 0
		var bd := INF
		for i in m:
			var dd := (pts[i] - p).length_squared()
			if dd < bd:
				bd = dd
				best = i
		return best
	var best_i := hint
	var best_d := INF
	for j in range(-radius, radius + 1):
		var i := (hint + j + m) % m
		var dd := (pts[i] - p).length_squared()
		if dd < best_d:
			best_d = dd
			best_i = i
	return best_i


## Distance along the track (m) of point p, given its nearest sample index.
func progress_of(p: Vector3, i: int) -> float:
	var along := (p - pts[i]).dot(tans[i])
	return wrap_d(i * length / pts.size() + along)


func lateral_of(p: Vector3, i: int) -> float:
	return (p - pts[i]).dot(rights[i])


func max_curv(d0: float, d1: float) -> float:
	var m := pts.size()
	var i0 := index_at(d0)
	var n := int((d1 - d0) / STEP) + 1
	var best := 0.0
	for k in n:
		best = max(best, curv[(i0 + k) % m])
	return best


## Transform for a grid slot / respawn: on the centerline at distance d, lateral offset.
func xform_at(d: float, lateral: float) -> Transform3D:
	var p := sample(d) + right_at(d) * lateral
	var t := tangent_at(d)
	var basis := Basis(Vector3.UP, atan2(t.x, t.z))
	return Transform3D(basis, p + Vector3(0, 0.05, 0))


# ---------------------------------------------------------------- building

func _mat(color: Color, rough := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	return m


func _build_ground() -> void:
	var img := Image.create(256, 256, false, Image.FORMAT_RGB8)
	var noise := FastNoiseLite.new()
	noise.frequency = 0.05
	for y in 256:
		for x in 256:
			var n := noise.get_noise_2d(x, y) * 0.5 + 0.5
			var g := 0.42 + n * 0.14 + _rng.randf() * 0.05
			img.set_pixel(x, y, Color(0.30 + n * 0.08, g * 0.92, 0.18))
	img.generate_mipmaps()
	var tex := ImageTexture.create_from_image(img)
	var mat := _mat(Color.WHITE)
	mat.albedo_texture = tex
	mat.uv1_scale = Vector3(60, 60, 1)
	var plane := PlaneMesh.new()
	plane.size = Vector2(1400, 1100)
	var mi := MeshInstance3D.new()
	mi.mesh = plane
	mi.material_override = mat
	mi.position = Vector3(0, -0.02, 140)
	add_child(mi)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = WorldBoundaryShape3D.new()
	body.add_child(cs)
	add_child(body)


func _road_texture() -> ImageTexture:
	var w := 128
	var h := 256
	var img := Image.create(w, h, false, Image.FORMAT_RGB8)
	for y in h:
		for x in w:
			var v := 0.20 + _rng.randf() * 0.05
			var c := Color(v, v, v * 1.04)
			var u := float(x) / w
			if (u > 0.035 and u < 0.065) or (u > 0.935 and u < 0.965):
				c = Color(0.92, 0.92, 0.9)
			elif u > 0.488 and u < 0.512 and y < h * 0.45:
				c = Color(0.85, 0.85, 0.8)
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _build_road() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var m := pts.size()
	for i in m + 1:
		var k := i % m
		var v := i * STEP / 12.0
		var l := pts[k] - rights[k] * half
		var r := pts[k] + rights[k] * half
		if i > 0:
			var kp := (i - 1) % m
			var vp := (i - 1) * STEP / 12.0
			var lp := pts[kp] - rights[kp] * half
			var rp := pts[kp] + rights[kp] * half
			_quad(st, lp, rp, r, l, Vector2(0, vp), Vector2(1, vp), Vector2(1, v), Vector2(0, v))
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := _mat(Color.WHITE, 0.75)
	mat.albedo_texture = _road_texture()
	mi.material_override = mat
	mi.position.y = 0.0
	add_child(mi)


func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, ua := Vector2.ZERO, ub := Vector2.ZERO, uc := Vector2.ZERO, ud := Vector2.ZERO) -> void:
	# a-b-c-d counter-clockwise seen from above (normal up)
	for pair in [[a, ua], [c, uc], [b, ub], [a, ua], [d, ud], [c, uc]]:
		st.set_uv(pair[1])
		st.add_vertex(pair[0])


func _build_curbs() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var m := pts.size()
	var red := Color(0.85, 0.12, 0.1)
	var white := Color(0.95, 0.95, 0.95)
	for i in m:
		if curv[i] < 0.012:
			continue
		var j := (i + 1) % m
		var col := red if i % 2 == 0 else white
		st.set_color(col)
		for side: float in [-1.0, 1.0]:
			var in0 := pts[i] + rights[i] * side * (half - 0.2)
			var out0 := pts[i] + rights[i] * side * (half + 1.4)
			var in1 := pts[j] + rights[j] * side * (half - 0.2)
			var out1 := pts[j] + rights[j] * side * (half + 1.4)
			var lift := Vector3(0, 0.03, 0)
			if side > 0:
				_quad(st, in0 + lift, out0 + lift, out1 + lift, in1 + lift)
			else:
				_quad(st, out0 + lift, in0 + lift, in1 + lift, out1 + lift)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	var mat := _mat(Color.WHITE, 0.8)
	mat.vertex_color_use_as_albedo = true
	mi.material_override = mat
	add_child(mi)


func _build_start_line() -> void:
	var img := Image.create(16, 2, false, Image.FORMAT_RGB8)
	for x in 16:
		for y in 2:
			img.set_pixel(x, y, Color.WHITE if (x + y) % 2 == 0 else Color(0.08, 0.08, 0.08))
	var tex := ImageTexture.create_from_image(img)
	var mat := _mat(Color.WHITE)
	mat.albedo_texture = tex
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	var q := PlaneMesh.new()
	q.size = Vector2(width, 1.6)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = mat
	var t := tangent_at(0.0)
	mi.basis = Basis(Vector3.UP, atan2(t.x, t.z) + PI * 0.5)
	mi.position = sample(0.0) + Vector3(0, 0.04, 0)
	add_child(mi)
	# grid slots
	var slot_mat := _mat(Color(0.9, 0.9, 0.9))
	for k in 6:
		var x := xform_at(-12.0 - k * 7.0, (-3.2 if k % 2 == 0 else 3.2))
		var s := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		pm.size = Vector2(2.6, 0.25)
		s.mesh = pm
		s.material_override = slot_mat
		s.transform = x
		s.position += x.basis.z * 2.6 + Vector3(0, 0.03, 0)
		add_child(s)


# ---------------------------------------------------------------- props

## Mesh + centering transform of a Kenney model (single-mesh scenes).
func _prop_mesh(name: String) -> Array:
	if _mesh_cache.has(name):
		return _mesh_cache[name]
	var scene: PackedScene = load("res://assets/props/%s.glb" % name)
	var root := scene.instantiate()
	var meshes := []
	_collect_meshes(root, Transform3D.IDENTITY, meshes)
	root.free()
	_mesh_cache[name] = meshes
	return meshes


func _collect_meshes(node: Node, xf: Transform3D, out: Array) -> void:
	var here := xf
	if node is Node3D:
		here = xf * (node as Node3D).transform
	if node is MeshInstance3D and (node as MeshInstance3D).mesh:
		out.append([(node as MeshInstance3D).mesh, here])
	for c in node.get_children():
		_collect_meshes(c, here, out)


## Places a prop: origin at the model's own origin, scaled, facing yaw.
func place(name: String, pos: Vector3, yaw: float, scale := PROP_SCALE) -> Node3D:
	var holder := Node3D.new()
	holder.position = pos
	holder.rotation.y = yaw
	holder.scale = Vector3.ONE * scale
	for pair in _prop_mesh(name):
		var mi := MeshInstance3D.new()
		mi.mesh = pair[0]
		mi.transform = pair[1]
		holder.add_child(mi)
	add_child(holder)
	return holder


func _multimesh(name: String, xforms: Array) -> void:
	for pair in _prop_mesh(name):
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = pair[0]
		mm.instance_count = xforms.size()
		for k in xforms.size():
			mm.set_instance_transform(k, xforms[k] * pair[1])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		add_child(mmi)


func _build_barriers() -> void:
	var m := pts.size()
	var faces := PackedVector3Array()
	var white := []
	var red := []
	for side: float in [-1.0, 1.0]:
		var prev := Vector3.INF
		for i in m:
			var off := half + runoff[i]
			var p := pts[i] + rights[i] * side * off
			# skip where another part of the track passes close by
			var ok := dist_to_track(p) > half + 2.5
			if ok:
				var t := tans[i]
				var yaw := atan2(t.x, t.z) + PI * 0.5
				var xf := Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3(8, 7, 8)), p + t * 1.0)
				if (i / 2) % 2 == 0:
					white.append(xf)
				else:
					red.append(xf)
				if prev != Vector3.INF:
					_wall_quad(faces, prev, p, 1.6)
				prev = p
			else:
				prev = Vector3.INF
	_multimesh("barrierWhite", white)
	_multimesh("barrierRed", red)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	cs.shape = shape
	body.add_child(cs)
	add_child(body)


func _wall_quad(faces: PackedVector3Array, a: Vector3, b: Vector3, h: float) -> void:
	var up := Vector3(0, h, 0)
	var lo := Vector3(0, -0.5, 0)
	faces.append_array([a + lo, b + lo, b + up, a + lo, b + up, a + up])


func _build_scenery() -> void:
	var m := pts.size()
	var start_t := tangent_at(0.0)
	var start_yaw := atan2(start_t.x, start_t.z)
	# Grandstands along the outside of the main straight (driver's left)
	for k in range(-8, 6):
		var d := k * 11.0 - 6.0
		var p := sample(d) - right_at(d) * (half + 10.0)
		place("grandStandCovered", p, start_yaw - PI * 0.5, 11.0)
	# Pit garages on the inside
	for k in range(-6, 3):
		var d := k * 10.0 - 20.0
		var p := sample(d) + right_at(d) * (half + 9.0)
		place("pitsGarage" if k != -1 else "pitsOffice", p, start_yaw + PI * 0.5, 10.0)
	# Start gantry
	var g := sample(0.0) - right_at(0.0) * (half + 1.5)
	place("overheadLights", g, start_yaw - PI * 0.5, 13.0)
	place("flagCheckers", sample(0.0) + right_at(0.0) * (half + 2.0), start_yaw, 6.0)
	# Banner towers, billboards and flags on the outside of corners
	var placed := []
	for i in range(0, m, 6):
		if curv[i] < 0.02:
			continue
		var side := -1.0 if turn[i] > 0 else 1.0   # outside of the bend
		var p := pts[i] + rights[i] * side * (half + runoff[i] + 6.0)
		if dist_to_track(p) < half + 6.0:
			continue
		var close := false
		for q in placed:
			if (q - p).length() < 45.0:
				close = true
		if close:
			continue
		placed.append(p)
		var yaw := atan2(tans[i].x, tans[i].z) + (PI * 0.5 if side < 0 else -PI * 0.5)
		var pick := placed.size() % 3
		if pick == 0:
			place("billboard", p, yaw, 10.0)
		elif pick == 1:
			place("bannerTowerRed", p, yaw, 8.0)
		else:
			place("bannerTowerGreen", p, yaw, 8.0)
	# Light posts every ~40 m on both sides (used at night)
	var posts := []
	for i in range(0, m, 20):
		for side: float in [-1.0, 1.0]:
			var p := pts[i] + rights[i] * side * (half + runoff[i] + 2.0)
			if dist_to_track(p) < half + 2.0:
				continue
			var yaw := atan2(tans[i].x, tans[i].z) + (PI * 0.5 if side > 0 else -PI * 0.5)
			posts.append(Transform3D(Basis(Vector3.UP, yaw) * Basis.from_scale(Vector3.ONE * 10.0), p))
	_multimesh("lightPostModern", posts)
	light_posts = posts
	# Tents and a camera tower in the infield
	place("tentLong", Vector3(40, 0, 60), 0.3, 10.0)
	place("tent", Vector3(10, 0, 70), -0.2, 10.0)
	place("tent", Vector3(-20, 0, 62), 0.1, 10.0)
	place("radarEquipment", Vector3(120, 0, 70), 0.0, 9.0)
	# Trees: scattered outside the barriers
	var trees_l := []
	var trees_s := []
	var tries := 0
	while trees_l.size() + trees_s.size() < 520 and tries < 6000:
		tries += 1
		var p := Vector3(_rng.randf_range(-330, 360), 0, _rng.randf_range(-90, 380))
		var dt := dist_to_track(p)
		if dt < half + 16.0:
			continue
		if dt == INF and _rng.randf() < 0.6:
			continue
		if p.z < -30 and p.x > -170 and p.x < 120:
			continue   # keep the grandstand view clear
		var s := _rng.randf_range(7.0, 11.0)
		var xf := Transform3D(Basis(Vector3.UP, _rng.randf() * TAU) * Basis.from_scale(Vector3.ONE * s), p)
		if _rng.randf() < 0.6:
			trees_l.append(xf)
		else:
			trees_s.append(xf)
	_multimesh("treeLarge", trees_l)
	_multimesh("treeSmall", trees_s)


var light_posts := []
