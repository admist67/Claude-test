extends SceneTree
## Draws the pictures of the menu from the models of the game and writes them to ui/cards/:
##   render_cards.gd -- FOLDER tools [id …]      the tools on a transparent ground, tool_<id>.webp
##   render_cards.gd -- FOLDER mods [id …]       the tools with a modification, mods/<id>.webp
##   render_cards.gd -- FOLDER maps [id …]       the maps as the player sees them, map_<id>.webp
##   render_cards.gd -- FOLDER backdrop          the first picture of the main menu, backdrop.webp
##   render_cards.gd -- FOLDER base              the first picture of the base, base.webp
## FOLDER gets the same pictures as PNG. A new map only needs a line in VIEWS.

const CARDS := "res://ui/cards/"
const TOOL_SIZE := Vector2i(768, 512)
const MAP_SIZE := Vector2i(1920, 864)
## Wider than any phone, as high as the interface: the menu cuts off the sides.
const BACKDROP_SIZE := Vector2i(1800, 720)
## The view of the base keeps its width: on a wider screen the menu cuts off sky and ground.
const BASE_SIZE := Vector2i(1800, 1350)
## Drawn so many times bigger and then reduced: smoother edges than any other way.
const FINER := 2
const QUALITY := 0.86
const FOV := 16.0
## Far above the ground, or the surfaces would think they are splashed with its mud.
const SHELF := Vector3(0, 60, 0)
const HANDS: Array[String] = ["left", "left_arm", "right", "right_arm", "hand", "hand_arm"]
## Models of a picture as [model, position, turn in degrees, size], then the turn of the whole in degrees:
## around the view, tilt and the turn that shows its side.
const TOOLS := {
	&"hammer": [[["hammer/hammer", Vector3.ZERO, Vector3.ZERO]], Vector3(-50, 50, 30)],
	&"charge":
	[
		[
			["charge/charge", Vector3.ZERO, Vector3.ZERO],
			["charge/remote", Vector3(0.17, 0.06, 0.02), Vector3(-34, -30, -14)],
		],
		Vector3(4, 32, 28)
	],
	&"cannon":
	[
		[
			["cannon/cannon", Vector3.ZERO, Vector3.ZERO],
			["cannon/ball", Vector3(0.1, -0.22, -0.42), Vector3.ZERO],
		],
		Vector3(16, 14, -58)
	],
	&"rocket":
	[
		[
			["rocket/launcher", Vector3.ZERO, Vector3.ZERO],
			["rocket/rocket", Vector3(0.05, -0.27, -0.30), Vector3.ZERO],
		],
		Vector3(18, 14, -58)
	],
	&"saw": [[["saw/chainsaw", Vector3.ZERO, Vector3.ZERO]], Vector3(14, 16, -66)],
	&"breaker": [[["breaker/breaker", Vector3.ZERO, Vector3.ZERO]], Vector3(-24, 14, -68)],
	&"winch": [[["winch/winch", Vector3.ZERO, Vector3.ZERO]], Vector3(14, 18, -56)],
	&"beacon":
	[
		[
			["beacon/bomb", Vector3.ZERO, Vector3.ZERO],
			["beacon/flare", Vector3(0.62, -0.02, 0.36), Vector3(80, 0, 24), 2.4],
		],
		Vector3(-30, 14, -62)
	],
	&"disc":
	[
		[
			["disc/launcher", Vector3.ZERO, Vector3.ZERO],
			["disc/disc", Vector3(-0.30, -0.10, -0.16), Vector3(64, 24, 0), 1.25],
		],
		Vector3(10, 26, -52)
	],
	&"barrel":
	[
		[
			["barrel/barrel", Vector3.ZERO, Vector3(0, 186, 0)],
			["barrel/barrel", Vector3(-0.50, 0, -0.34), Vector3(0, 214, 0)],
			["barrel/powder", Vector3(0.40, 0.09, 0.12), Vector3(0, 128, 0), 1.25],
		],
		Vector3(0, 14, 0)
	],
}
## Where a modification needs another picture than its tool with the new parts on it, written like
## TOOLS. A model may be followed by its nodes, "mods.glb:heavy": then the others are left out.
const MODS := {
	&"maul": [[["hammer/mods:maul", Vector3.ZERO, Vector3.ZERO]], Vector3(-48, 38, 112)],
	&"sticky":
	[
		[
			["charge/sticky", Vector3.ZERO, Vector3.ZERO],
			["charge/remote", Vector3(0.21, 0.05, 0.02), Vector3(-34, -30, -14)],
		],
		Vector3(4, 24, 28)
	],
	&"shaped":
	[
		[
			["charge/shaped", Vector3(0, 0.15, 0.02), Vector3(62, 0, 0)],
			["charge/shaped", Vector3(0.29, 0.02, -0.12), Vector3(0, 60, 0)],
		],
		Vector3(0, 20, 158)
	],
	&"salvo":
	[
		[
			["rocket/mods:salvo", Vector3.ZERO, Vector3.ZERO],
			["rocket/small", Vector3(0.05, -0.24, -0.22), Vector3.ZERO],
			["rocket/small", Vector3(0.05, -0.30, -0.40), Vector3.ZERO],
		],
		Vector3(18, 14, -122)
	],
	&"tandem":
	[
		[
			["rocket/launcher", Vector3.ZERO, Vector3.ZERO],
			["rocket/mods:tandem", Vector3.ZERO, Vector3.ZERO],
			["rocket/tandem", Vector3(0.05, -0.27, -0.30), Vector3.ZERO],
		],
		Vector3(18, 14, -58)
	],
	&"row":
	[
		[
			["beacon/bomb_small", Vector3.ZERO, Vector3.ZERO],
			["beacon/bomb_small", Vector3(0.0, 0.36, -0.26), Vector3.ZERO],
			["beacon/bomb_small", Vector3(0.0, 0.72, -0.52), Vector3.ZERO],
			["beacon/flare_row", Vector3(0.30, -0.14, 0.62), Vector3(80, 0, 24), 2.4],
		],
		Vector3(-24, 14, -62)
	],
	&"iron":
	[
		[
			["beacon/iron", Vector3.ZERO, Vector3.ZERO],
			["beacon/flare_iron", Vector3(0.95, -0.25, 0.30), Vector3(0, 0, -12), 3.2],
		],
		Vector3(4, 12, -20)
	],
	&"rolling":
	[
		[
			["barrel/rolling", Vector3.ZERO, Vector3(90, 0, 0)],
			["barrel/rolling", Vector3(0.62, 0.0, 0.55), Vector3(90, 0, 40)],
		],
		Vector3(-6, 16, -52)
	],
	&"gravel":
	[
		[
			["barrel/gravel", Vector3.ZERO, Vector3(0, 186, 0)],
			["barrel/gravel", Vector3(-0.50, 0, -0.34), Vector3(0, 214, 0)],
			["barrel/powder", Vector3(0.40, 0.09, 0.12), Vector3(0, 128, 0), 1.25],
		],
		Vector3(0, 20, 0)
	],
	&"grape":
	[
		[
			["cannon/cannon", Vector3.ZERO, Vector3(0, 0, -26)],
			["cannon/mods:grape", Vector3.ZERO, Vector3(0, 0, -26)],
			["cannon/ball", Vector3(-0.02, -0.30, -0.66), Vector3.ZERO, 0.42],
			["cannon/ball", Vector3(0.08, -0.30, -0.56), Vector3(40, 0, 0), 0.42],
			["cannon/ball", Vector3(0.09, -0.30, -0.70), Vector3(0, 0, 70), 0.42],
			["cannon/ball", Vector3(0.05, -0.23, -0.64), Vector3(0, 50, 0), 0.42],
		],
		Vector3(12, 20, -50)
	],
	&"chainshot":
	[
		[
			["cannon/cannon", Vector3.ZERO, Vector3(0, 0, -26)],
			["cannon/mods:chainshot", Vector3.ZERO, Vector3(0, 0, -26)],
			["cannon/chainshot", Vector3(0.24, -0.26, -0.24), Vector3(0, 76, 8), 0.72],
		],
		Vector3(12, 20, -50)
	],
	&"twin":
	[
		[
			["winch/winch", Vector3.ZERO, Vector3.ZERO],
			["winch/mods:twin", Vector3.ZERO, Vector3.ZERO],
		],
		Vector3(-14, 22, 58)
	],
	&"climb":
	[
		[
			["winch/winch", Vector3.ZERO, Vector3.ZERO],
			["winch/mods:climb", Vector3.ZERO, Vector3.ZERO],
		],
		Vector3(18, 18, -124)
	],
}
## Eyes and target; without a line here a map is seen from the place where the player starts.
const VIEWS := {
	&"village": [Vector3(0.0, 2.5, -7.0), Vector3(5.6, 5.0, -40)],
	&"factory": [Vector3(24.6, 3.0, 29.0), Vector3(16.6, 8.4, -6.0)],
	&"site": [Vector3(21.2, 3.4, 24.6), Vector3(1.4, 13.0, -24.0)],
	&"base": [Vector3(-1.8, 3.1, 18.2), Vector3(2.6, 3.0, 0.0)],
	&"test_ground": [Vector3(3.4, 1.9, 1.5), Vector3(-0.6, 2.2, -12)],
}

var _folder := ""


func _initialize() -> void:
	_run()


func _run() -> void:
	await process_frame
	var args := Array(OS.get_cmdline_user_args())
	_folder = args.pop_front()
	var what: String = args.pop_front()
	match what:
		"tools":
			await _draw_tools(args)
		"mods":
			await _draw_mods(args)
		"maps":
			await _draw_maps(args)
		"backdrop":
			await _draw_backdrop()
		"base":
			await _draw_base()
	# Leaving in the usual way sometimes hangs in the software renderer.
	OS.kill(OS.get_process_id())


func _draw_tools(names: Array) -> void:
	var stages := {}
	for id: StringName in TOOLS:
		if names.is_empty() or String(id) in names:
			stages["tool_" + id] = _put_on_shelf(TOOLS[id])
	await _draw_stages(stages)


func _draw_mods(names: Array) -> void:
	DirAccess.make_dir_recursive_absolute(_folder + "/mods")
	var stages := {}
	for mod in Mods.ALL:
		if not names.is_empty() and String(mod.id) not in names:
			continue
		var stage := _put_on_shelf(MODS.get(mod.id, TOOLS[mod.tool]))
		stages["mods/" + mod.id] = stage
		if MODS.has(mod.id):
			continue
		# The tool as it is in the hand with this modification, only without the hands.
		var tool: PlayerTool = load(ToolCards.SCENE % ToolCards.of(mod.tool).scene).instantiate()
		var model: Node3D = stage.get_child(0)
		for part: String in tool.hides.get(mod.id, PackedStringArray()):
			if model.has_node(part):
				(model.get_node(part) as Node3D).visible = false
		var own := tool.get_node_or_null("Model/Mods/" + mod.id)
		if own:
			own.reparent(model, false)
			own.visible = true
			_take_hands_off(own)
		tool.free()
	await _draw_stages(stages)


## Name of the picture -> what is on it.
func _draw_stages(stages: Dictionary) -> void:
	var view := SubViewport.new()
	view.size = TOOL_SIZE * FINER
	view.transparent_bg = true
	view.own_world_3d = true
	view.msaa_3d = Viewport.MSAA_4X
	view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(view)
	_light(view)
	var camera := Camera3D.new()
	camera.fov = FOV
	view.add_child(camera)
	for title: String in stages:
		var stage: Node3D = stages[title]
		view.add_child(stage)
		SurfaceLibrary.dress(stage)
		_frame(camera, stage)
		await _drawn(6)
		var picture := view.get_texture().get_image()
		picture.fix_alpha_edges()
		picture.resize(TOOL_SIZE.x, TOOL_SIZE.y, Image.INTERPOLATE_LANCZOS)
		_save(picture, title)
		stage.free()


func _put_on_shelf(spec: Array) -> Node3D:
	var stage := Node3D.new()
	var turn := Vector3(deg_to_rad(spec[1].x), deg_to_rad(spec[1].y), deg_to_rad(spec[1].z))
	stage.transform = Transform3D(
		Basis(Vector3.BACK, turn.x) * Basis(Vector3.RIGHT, turn.y) * Basis(Vector3.UP, turn.z),
		SHELF
	)
	for part: Array in spec[0]:
		var file: PackedStringArray = (part[0] as String).split(":")
		var model: Node3D = load("res://tools_player/%s.glb" % file[0]).instantiate()
		if file.size() > 1:
			for node in model.get_children():
				if node.name not in file.slice(1):
					node.free()
		model.position = part[1]
		model.rotation_degrees = part[2]
		if part.size() > 3:
			model.scale = Vector3.ONE * float(part[3])
		_take_hands_off(model)
		stage.add_child(model)
	return stage


func _take_hands_off(model: Node3D) -> void:
	for hand in HANDS:
		if model.has_node(hand):
			model.get_node(hand).free()


## Puts the camera so that everything on the stage just fits in.
func _frame(camera: Camera3D, stage: Node3D) -> void:
	var box := AABB()
	for node: MeshInstance3D in stage.find_children("*", "MeshInstance3D", true, false):
		if not node.is_visible_in_tree():
			continue
		for i in node.mesh.get_surface_count():
			for point: Vector3 in node.mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]:
				var at := node.global_transform * point
				box = box.expand(at) if box.has_volume() else AABB(at, Vector3.ONE * 0.0001)
	var aspect := TOOL_SIZE.x / float(TOOL_SIZE.y)
	var tall := maxf(box.size.y, box.size.x / aspect) * 1.08
	var away := tall * 0.5 / tan(deg_to_rad(FOV * 0.5)) + box.size.z * 0.5
	camera.position = box.get_center() + Vector3.BACK * away
	camera.near = 0.1


## Low sun from the left, blue sky from above and an orange edge from behind, as in the game.
func _light(view: SubViewport) -> void:
	var look := StyleVariants.named("golden")
	var daylight: Daylight = load("res://core/daylight.tscn").instantiate()
	view.add_child(daylight)
	daylight.apply(look, SurfaceLibrary.solid("ground"))
	var world: Environment = (daylight.get_node("Environment") as WorldEnvironment).environment
	world.background_mode = Environment.BG_CLEAR_COLOR
	world.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	world.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	world.fog_enabled = false
	world.glow_enabled = false
	world.ambient_light_energy = 2.6
	world.tonemap_exposure = 1.15
	var sun: DirectionalLight3D = daylight.get_node("Sun")
	sun.rotation_degrees = Vector3(-38, -42, 0)
	sun.light_energy = 2.6
	sun.directional_shadow_max_distance = 12.0
	sun.light_color = Color(1.0, 0.89, 0.74)
	for lamp: Array in [
		[Vector3(-24, 152, 0), Color(1.0, 0.50, 0.18), 3.2],
		[Vector3(-12, 38, 0), Color(0.74, 0.85, 1.0), 1.3],
	]:
		var light := DirectionalLight3D.new()
		light.rotation_degrees = lamp[0]
		light.light_color = lamp[1]
		light.light_energy = lamp[2]
		view.add_child(light)


func _draw_maps(names: Array) -> void:
	Career.file = "user://render_cards.cfg"
	Career.forget()
	for card: MapCard in Atlas.cards() + [Atlas.base()]:
		if not names.is_empty() and String(card.id) not in names:
			continue
		root.size = MAP_SIZE
		var game: Node3D = load("res://scenes/game.tscn").instantiate()
		game.set("map_scene", load(card.scene))
		RenderingServer.render_loop_enabled = false
		root.add_child(game)
		game.get_node("FrameKeeper").process_mode = Node.PROCESS_MODE_DISABLED
		while not game.get("ready_to_play"):
			await process_frame
		(game.get_node("Hud") as CanvasLayer).visible = false
		var player: Player = game.get_node("Player")
		player.process_mode = Node.PROCESS_MODE_DISABLED
		player.tool().visible = false
		var camera := Camera3D.new()
		root.add_child(camera)
		camera.fov = 52.0
		camera.far = 500.0
		camera.global_transform = player.eyes()
		if VIEWS.has(card.id):
			camera.look_at_from_position(VIEWS[card.id][0], VIEWS[card.id][1])
		camera.make_current()
		root.msaa_3d = Viewport.MSAA_4X
		RenderingServer.render_loop_enabled = true
		await _drawn(4)
		_save(root.get_texture().get_image(), "map_" + card.id)
		game.queue_free()
		camera.queue_free()
		await process_frame


func _draw_backdrop() -> void:
	root.size = BACKDROP_SIZE
	RenderingServer.render_loop_enabled = false
	var backdrop: Backdrop = load("res://ui/menu/backdrop.tscn").instantiate()
	root.add_child(backdrop)
	await backdrop.ready_to_show
	backdrop.process_mode = Node.PROCESS_MODE_DISABLED
	root.msaa_3d = Viewport.MSAA_4X
	RenderingServer.render_loop_enabled = true
	await _drawn(4)
	_save(root.get_texture().get_image(), "backdrop")


## With nothing earned yet: that is how most will see it for the first time.
func _draw_base() -> void:
	Career.file = "user://render_cards.cfg"
	Career.forget()
	root.size = BASE_SIZE
	RenderingServer.render_loop_enabled = false
	var view: BaseView = load("res://ui/base/base_view.tscn").instantiate()
	root.add_child(view)
	await view.ready_to_show
	view.process_mode = Node.PROCESS_MODE_DISABLED
	root.msaa_3d = Viewport.MSAA_4X
	RenderingServer.render_loop_enabled = true
	await _drawn(4)
	_save(root.get_texture().get_image(), "base")


func _drawn(frames: int) -> void:
	for i in frames:
		await RenderingServer.frame_post_draw


func _save(picture: Image, name: String) -> void:
	picture.save_png("%s/%s.png" % [_folder, name])
	picture.save_webp(CARDS + name + ".webp", true, QUALITY)
	print("%s: %d KB" % [name, FileAccess.get_file_as_bytes(CARDS + name + ".webp").size() / 1024])
