extends SceneTree
## Draws the pictures of the brigade in the game itself and writes them to career/pictures/:
##   render_orders.gd -- FOLDER MAP orders [id …]    the place of each order, <id>.webp
##   render_orders.gd -- FOLDER MAP plan             MAP from the air, plan_MAP.webp
## MAP is village, factory or site. FOLDER gets the same pictures as PNG. A new order only needs a
## line in VIEWS.

const PICTURES := "res://career/pictures/"
const SIZE := Vector2i(1920, 864)
const QUALITY := 0.84
const FOV := 52.0
## Eyes and target.
const VIEWS := {
	&"shed": [Vector3(-15.6, 1.9, 8.8), Vector3(-22.0, 1.5, 3.2)],
	&"birches": [Vector3(1.6, 1.8, 36.0), Vector3(-0.6, 4.4, 18.0)],
	&"izba": [Vector3(-3.0, 2.0, 21.5), Vector3(-13.6, 2.7, 13.0)],
	&"tractor": [Vector3(-17.6, 2.3, -60.6), Vector3(-6.0, 0.6, -66.6)],
	&"fences": [Vector3(-3.6, 1.7, 11.0), Vector3(-7.0, 1.3, -8.0)],
	&"barn": [Vector3(-9.2, 2.0, -84.5), Vector3(-19.4, 2.7, -72.0)],
	&"chain": [Vector3(8.2, 1.9, -44.0), Vector3(18.5, 4.8, -36.0)],
	&"tower": [Vector3(-4.5, 2.2, -27.0), Vector3(14.0, 6.0, -23.4)],
	&"houses": [Vector3(0.4, 3.4, -10.0), Vector3(-1.2, 2.6, -60.0)],
	&"gatehouse": [Vector3(2.4, 1.9, 40.2), Vector3(-5.6, 2.3, 35.0)],
	&"silos": [Vector3(-43.0, 1.9, -1.5), Vector3(-31.0, 5.5, -12.0)],
	&"gantry": [Vector3(19.5, 2.0, 27.0), Vector3(32.5, 4.6, 18.0)],
	&"fuel": [Vector3(18.6, 1.9, -38.6), Vector3(31.0, 2.6, -41.6)],
	&"kiln": [Vector3(-5.5, 2.4, -27.5), Vector3(14.0, 5.0, -20.0)],
	&"office": [Vector3(-13.5, 1.9, 35.0), Vector3(-18.5, 5.2, 18.0)],
	&"stack": [Vector3(1.5, 2.2, 25.0), Vector3(3.0, 12.0, -5.0)],
	&"works": [Vector3(-35.0, 3.0, -29.0), Vector3(-20.0, 5.0, -22.0)],
	&"huts": [Vector3(2.8, 4.7, 34.6), Vector3(21.0, 1.5, 40.8)],
	&"scaffolds": [Vector3(15.2, 2.0, -5.6), Vector3(28.4, 4.7, -12.4)],
	&"wing": [Vector3(20.6, 2.1, 4.8), Vector3(33.0, 4.2, -10.4)],
	&"donor": [Vector3(-30.5, 1.5, -39.6), Vector3(-23.0, 1.6, -45.8)],
	&"crane": [Vector3(20.0, 2.0, 14.0), Vector3(7.0, 16.0, -22.0)],
	&"frame": [Vector3(-4.6, 2.4, -33.6), Vector3(14.0, 5.6, -45.0)],
	&"highrise": [Vector3(0.6, 2.2, 11.5), Vector3(-14.6, 13.4, -24.0)],
	&"leftovers": [Vector3(-45.0, 2.6, 7.5), Vector3(-33.0, 3.6, 2.5)],
}
## The plan: units a metre, see District, and how it is toned down so that the numbers stand out.
const PLAN_SCALE := 12.0
## Every place gets the same light, whatever the weather there: `LIGHT` is the mean grey.
const COLOR := 0.4
const LIGHT := 0.44
const TINT := Color(0.80, 0.76, 0.70)

var _folder := ""
var _place: District
var _game: Game
var _camera := Camera3D.new()


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var args := Array(OS.get_cmdline_user_args())
	_folder = args.pop_front()
	_place = District.of(StringName(args.pop_front()))
	var what: String = args.pop_front()
	root.size = Vector2i(_place.shot * PLAN_SCALE) if what == "plan" else SIZE
	root.msaa_3d = Viewport.MSAA_4X
	root.add_child(_camera)
	await _open()
	if what == "plan":
		await _draw_plan()
	else:
		for order in _place.orders:
			if args.is_empty() or String(order.id) in args:
				await _draw_order(order)
	# Leaving in the usual way sometimes hangs in the software renderer.
	OS.kill(OS.get_process_id())


func _open() -> void:
	RenderingServer.render_loop_enabled = false
	_game = load("res://scenes/game.tscn").instantiate()
	for card in Atlas.cards():
		if card.id == _place.map:
			_game.map_scene = load(card.scene)
	root.add_child(_game)
	_game.get_node("FrameKeeper").process_mode = Node.PROCESS_MODE_DISABLED
	while not _game.ready_to_play:
		await process_frame
	(_game.get_node("Hud") as CanvasLayer).visible = false
	_game.player.process_mode = Node.PROCESS_MODE_DISABLED
	_game.player.tool().visible = false
	for one in root.get_children():
		if one is LoadingScreen:
			one.queue_free()
	_camera.make_current()


func _draw_order(order: Order) -> void:
	var lane: Lane
	var gone := order.away.duplicate()
	# What is over and done with by then.
	for other in _place.orders:
		if other.id == order.after or (order.each and other != order):
			gone.append_array(other.targets + other.leans)
	for structure in Order.find(_game.demolition, gone):
		_game.demolition.clear_away(structure)
	if order.lane:
		lane = Lane.new(order.lane)
		_game.add_child(lane)
	_camera.fov = FOV
	_camera.far = 500.0
	_camera.look_at_from_position(VIEWS[order.id][0], VIEWS[order.id][1])
	_save(await _picture(), String(order.id))
	if lane:
		lane.queue_free()


func _draw_plan() -> void:
	for world: WorldEnvironment in _game.find_children("*", "WorldEnvironment", true, false):
		world.environment.fog_enabled = false
	for many: MultiMeshInstance3D in _game.find_children("*", "MultiMeshInstance3D", true, false):
		many.visibility_range_end = 0.0
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.size = _place.shot.y
	_camera.near = 1.0
	_camera.far = 200.0
	# The street runs from left to right, as one comes in.
	var middle := Vector3(_place.middle.y, 90, _place.middle.x)
	_camera.global_transform = Transform3D(Basis(Vector3.FORWARD, Vector3.LEFT, Vector3.UP), middle)
	var picture := await _picture()
	picture.convert(Image.FORMAT_RGB8)
	var small := picture.duplicate() as Image
	small.resize(64, 64, Image.INTERPOLATE_LANCZOS)
	var sum := 0.0
	for i in 64 * 64:
		sum += log(maxf(small.get_pixel(i % 64, i / 64).get_luminance(), 0.01))
	var gamma := log(LIGHT) / (sum / (64.0 * 64.0))
	for y in picture.get_height():
		for x in picture.get_width():
			var color := picture.get_pixel(x, y)
			var grey := color.get_luminance()
			color = Color(grey, grey, grey).lerp(color, COLOR)
			color = Color(pow(color.r, gamma), pow(color.g, gamma), pow(color.b, gamma)) * TINT
			picture.set_pixel(x, y, color)
	_save(picture, "plan_" + _place.map)


func _picture() -> Image:
	RenderingServer.render_loop_enabled = true
	for i in 5:
		await RenderingServer.frame_post_draw
	return root.get_texture().get_image()


func _save(picture: Image, name: String) -> void:
	picture.save_png("%s/%s.png" % [_folder, name])
	picture.save_webp(PICTURES + name + ".webp", true, QUALITY)
	var length := FileAccess.get_file_as_bytes(PICTURES + name + ".webp").size()
	print("%s: %d KB" % [name, length / 1024])
