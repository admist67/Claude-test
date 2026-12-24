extends SceneTree
## Looks at buildings one by one in the light of the game: -- OUT_PREFIX NAME [NAME ...]
## Per building four pictures: whole from two corners, and 0.6 s and 5 s after charges at its foot.
## Also says whether it stands by itself, how much of it falls and how long the ticks took.
## Options: look=NAME of StyleVariants, blast=JOULES (60000), at=X,Y,Z of one single charge in the
## building's own space, eye=X,Y,Z and to=X,Y,Z for one more picture, "inside".

const EYES := 1.64
const RADIUS := 3.2
const PUSH := 9.0

var _site: Worksite
var _camera := Camera3D.new()
var _worst := 0.0
var _options := {"look": "golden", "blast": "60000"}


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var args := Array(OS.get_cmdline_user_args())
	var prefix: String = args.pop_front()
	var names: Array[String] = []
	for arg: String in args:
		if "=" in arg:
			_options[arg.get_slice("=", 0)] = arg.get_slice("=", 1)
		else:
			names.append(arg)
	root.msaa_3d = Viewport.MSAA_DISABLED
	RenderingServer.directional_shadow_atlas_set_size(2048, true)
	var daylight: Daylight = load("res://core/daylight.tscn").instantiate()
	root.add_child(daylight)
	daylight.apply(StyleVariants.named(_options.look), SurfaceLibrary.solid("ground"))
	var floor_body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	shape.shape = WorldBoundaryShape3D.new()
	floor_body.add_child(shape)
	root.add_child(floor_body)
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(400, 400)
	ground.mesh = plane
	ground.material_override = SurfaceLibrary.solid("ground")
	root.add_child(ground)
	root.add_child(_camera)
	_camera.fov = 60.0
	_camera.far = 500.0
	RenderingServer.render_loop_enabled = false
	for building in names:
		await _look_at(building, prefix)
	quit()


func _look_at(building: String, prefix: String) -> void:
	seed(5)
	_site = load("res://destruction/demolition.tscn").instantiate()
	_site.patient = true
	root.add_child(_site)
	var from := Time.get_ticks_msec()
	var structure := _site.add_building(building, Transform3D.IDENTITY)
	_site.finish_map()
	var took := Time.get_ticks_msec() - from
	var box := structure.box
	structure.needs_solve = true
	await _wait(3.0)
	var stands := _site.destroyed() == 0.0 and structure.failing.is_empty()
	_worst = 0.0
	await _shot(prefix, building, "0", box, Vector3(-0.75, 0, 1.0))
	await _shot(prefix, building, "1", box, Vector3(1.0, 0, -0.7))
	if _options.has("eye"):
		_camera.look_at_from_position(_vector(_options.eye), _vector(_options.to))
		await _save("%s_%s_inside.png" % [prefix, building])
	_blow_up(box)
	await _wait(0.6)
	await _shot(prefix, building, "2", box, Vector3(-0.75, 0, 1.0))
	await _wait(4.4)
	await _shot(prefix, building, "3", box, Vector3(-0.75, 0, 1.0))
	var plan := structure.blueprint
	print(
		(
			"| %s: size %.1v, %d elements, %d shards, %d bonds, %.0f t, loaded in %d ms"
			% [
				building,
				box.size,
				plan.element_count,
				plan.shard_count,
				plan.bond_a.size(),
				structure.total_mass / 1000.0,
				took
			]
		)
	)
	print(
		(
			"|   stands by itself: %s, fallen %.0f%%, debris %d, worst tick %.1f ms"
			% [stands, _site.destroyed() * 100.0, _site.debris_count(), _worst * 1000.0]
		)
	)
	_site.queue_free()
	await process_frame


func _blow_up(box: AABB) -> void:
	var joules := float(_options.blast)
	if _options.has("at"):
		_site.explode(_vector(_options.at), joules, RADIUS, PUSH)
		return
	for i in 4:
		var angle := i * PI * 0.5 + PI * 0.25
		var spot := box.get_center() + Vector3(sin(angle), 0, cos(angle)) * box.size * 0.36
		spot.y = 0.9
		_site.explode(spot, joules, RADIUS, PUSH)


func _shot(prefix: String, building: String, name: String, box: AABB, way: Vector3) -> void:
	var middle := box.get_center()
	var wide := maxf(box.size.length() * 0.5, 0.6)
	var from := middle + way.normalized() * (wide / tan(deg_to_rad(30.0)) * 0.95 + 0.4)
	from.y = maxf(EYES, box.size.y * 0.55)
	_camera.look_at_from_position(from, Vector3(middle.x, box.size.y * 0.42, middle.z))
	await _save("%s_%s_%s.png" % [prefix, building, name])


func _save(path: String) -> void:
	RenderingServer.render_loop_enabled = true
	for i in 3:
		await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(path)
	RenderingServer.render_loop_enabled = false


func _wait(seconds: float) -> void:
	for i in ceili(seconds * 60.0):
		await physics_frame
		_worst = maxf(_worst, Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS))


func _vector(text: String) -> Vector3:
	var parts := text.split_floats(",")
	return Vector3(parts[0], parts[1], parts[2])
