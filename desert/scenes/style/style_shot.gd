extends Node3D
## Renders one style direction with the phone renderer.
## godot --path . res://scenes/style/style_shot.tscn --
## --variant gold --data DIR --out a.png --cam chase

const LOOKS := {
	"gold":
	{
		haze = Color("e9b98a"),
		haze_sun = Color("ffdca0"),
		density = 0.00085,
		height = 70.0,
		sun = Color("ffcf96"),
		sun_energy = 2.3,
		ambient = 0.85,
		exposure = 1.0,
		zenith = Color("3f6fa8"),
		middle = Color("9db4c4"),
		clouds = 0.42,
		stretch = 3.4,
		cloud_light = Color("ffe9cf"),
		cloud_dark = Color("a99ba6"),
		disc = Color("ffd59a"),
		stars = 0.0,
		sand = Color("d2a677"),
		sand_deep = Color("b38355"),
		clay = Color("b5946f"),
		band = 0.16,
		bands = [Color("a5623a"), Color("c58a58"), Color("7a4630")],
		paint = Color("12707a"),
		paint2 = Color("efe8da"),
		dust = 0.45,
		dust_col = Color("d0a67a"),
		lamps = 0.6,
		puff = Color("f5d6ae"),
		puff_dark = Color("ab8665"),
		puffs = 1.0,
		glow = 0.5,
		contrast = 1.08,
		saturation = 1.10,
	},
	"red":
	{
		haze = Color("c9a89a"),
		haze_sun = Color("f3cfae"),
		density = 0.00042,
		height = 90.0,
		sun = Color("ffdcb4"),
		sun_energy = 2.5,
		ambient = 0.8,
		exposure = 0.98,
		zenith = Color("235a9c"),
		middle = Color("7fa9cc"),
		clouds = 0.50,
		stretch = 1.7,
		cloud_light = Color("fff4e6"),
		cloud_dark = Color("8f93a6"),
		disc = Color("ffe2b8"),
		stars = 0.0,
		sand = Color("bd7a55"),
		sand_deep = Color("9a5539"),
		clay = Color("ab7152"),
		band = 0.14,
		bands = [Color("a3553a"), Color("c68260"), Color("6e3a2a")],
		paint = Color("e0a213"),
		paint2 = Color("26262a"),
		dust = 0.5,
		dust_col = Color("b5785a"),
		lamps = 0.3,
		puff = Color("e3ab88"),
		puff_dark = Color("94604a"),
		puffs = 0.9,
		glow = 0.35,
		contrast = 1.12,
		saturation = 1.12,
	},
	"haze":
	{
		haze = Color("b48554"),
		haze_sun = Color("ffd38a"),
		density = 0.0075,
		height = 55.0,
		sun = Color("ffb464"),
		sun_energy = 1.7,
		ambient = 0.95,
		exposure = 1.0,
		zenith = Color("8f6640"),
		middle = Color("b98a55"),
		clouds = 0.35,
		stretch = 4.0,
		cloud_light = Color("dba25f"),
		cloud_dark = Color("7d5233"),
		disc = Color("ffe1a0"),
		stars = 0.0,
		sand = Color("b89063"),
		sand_deep = Color("947046"),
		clay = Color("9c7d58"),
		band = 0.85,
		bands = [Color("7d4a27"), Color("93592f"), Color("5c3520")],
		paint = Color("2b2d2f"),
		paint2 = Color("c9501a"),
		dust = 0.85,
		dust_col = Color("b08c5e"),
		lamps = 5.0,
		puff = Color("eab068"),
		puff_dark = Color("8a5a30"),
		puffs = 1.6,
		glow = 0.9,
		contrast = 1.10,
		saturation = 1.0,
	},
	"dusk":
	{
		haze = Color("b095a8"),
		haze_sun = Color("ffab7e"),
		density = 0.0011,
		height = 60.0,
		sun = Color("ffa070"),
		sun_energy = 1.9,
		ambient = 1.0,
		exposure = 1.12,
		zenith = Color("26305f"),
		middle = Color("8a7fb0"),
		clouds = 0.55,
		stretch = 4.2,
		cloud_light = Color("ffb59a"),
		cloud_dark = Color("6d5f8c"),
		disc = Color("ffb27a"),
		stars = 0.8,
		sand = Color("c6a08f"),
		sand_deep = Color("a07d76"),
		clay = Color("9c827a"),
		band = 0.20,
		bands = [Color("8c5650"), Color("b07a68"), Color("5f3d45")],
		paint = Color("c23a22"),
		paint2 = Color("efe6dc"),
		dust = 0.4,
		dust_col = Color("c49281"),
		lamps = 6.0,
		puff = Color("f0ab8e"),
		puff_dark = Color("8f6c76"),
		puffs = 0.9,
		glow = 0.8,
		contrast = 1.08,
		saturation = 1.08,
	},
}

const ORDER: Array[String] = ["gold", "red", "haze", "dusk"]

var _args: Dictionary[String, String] = {}
var _look: Dictionary
var _biome: Dictionary
var _data := ""
var _textures: Dictionary[String, ImageTexture] = {}


func _ready() -> void:
	var raw := OS.get_cmdline_user_args()
	for i in range(0, raw.size() - 1, 2):
		_args[raw[i].trim_prefix("--")] = raw[i + 1]
	var variant: String = _args["variant"]
	_data = _args["data"]
	for n: String in ["noise", "sand_ripple", "sand_grain", "clay", "rock", "puff"]:
		_textures[n] = _load_texture("%s/%s.png" % [_data, n])
	_textures["tracks"] = _load_texture("%s/%s/tracks.png" % [_data, variant])
	var meta: Dictionary = JSON.parse_string(
		FileAccess.get_file_as_string("%s/%s/meta.json" % [_data, variant])
	)
	_blend_looks(variant, meta)
	_build_biomes("%s/%s" % [_data, variant], meta)
	var s: Array = meta["sun"]
	var sun := Vector3(s[0], s[1], s[2])
	get_viewport().msaa_3d = Viewport.MSAA_4X
	_build_air(sun)
	_build_ground("%s/%s" % [_data, variant], meta)
	_build_nature(meta)
	var car := _build_car(meta)
	_build_dust(car, meta)
	_place_camera(car)
	for i in 6:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(_args["out"])
	print("SHOT ", _args["out"])
	get_tree().quit()


## The air at a point is the mix of the biomes around it: colours, haze, clouds and light.
func _blend_looks(variant: String, meta: Dictionary) -> void:
	if LOOKS.has(variant):
		_look = LOOKS[variant]
		return
	var w: Array = meta["weights"]
	for key: String in LOOKS["gold"]:
		var first: Variant = LOOKS["gold"][key]
		if first is Array:
			continue
		var sum: Variant = first * 0.0
		for i in 4:
			sum += LOOKS[ORDER[i]][key] * float(w[i])
		_look[key] = sum
	_look.paint = LOOKS["gold"].paint
	_look.paint2 = LOOKS["gold"].paint2


func _build_biomes(dir: String, meta: Dictionary) -> void:
	var single := LOOKS.has(_args["variant"])
	var image: Image
	var rect := Vector4(-1.0, -1.0, 2.0, 2.0)
	if single:
		image = Image.create(1, 1, false, Image.FORMAT_RGBA8)
		image.fill(Color(1, 0, 0, 0))
	else:
		var size := int(meta["biome_size"])
		image = Image.create_from_data(
			size, size, false, Image.FORMAT_RGBAF, FileAccess.get_file_as_bytes(dir + "/biomes.bin")
		)
		image.convert(Image.FORMAT_RGBA8)
		var half := float(meta["half"])
		rect = Vector4(-half, -half, half * 2.0, half * 2.0)
	_biome = {biome_map = ImageTexture.create_from_image(image), biome_rect = rect}
	for i in 3:
		_biome[["band_a", "band_b", "band_c"][i]] = _four(
			func(l: Dictionary) -> Color: return l.bands[i]
		)


func _four(pick: Callable) -> PackedColorArray:
	var out := PackedColorArray()
	for look_name: String in ORDER:
		out.append(
			pick.call(LOOKS[_args["variant"]] if LOOKS.has(_args["variant"]) else LOOKS[look_name])
		)
	return out


func _load_texture(path: String) -> ImageTexture:
	var image := Image.load_from_file(path)
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


func _material(path: String, params: Dictionary) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load(path)
	for key: String in params:
		m.set_shader_parameter(key, params[key])
	if path.ends_with("sand.gdshader") or path.ends_with("rock.gdshader"):
		for key: String in _biome:
			m.set_shader_parameter(key, _biome[key])
	return m


func _build_air(sun: Vector3) -> void:
	RenderingServer.global_shader_parameter_set("haze_color", _look.haze)
	RenderingServer.global_shader_parameter_set("haze_sun_color", _look.haze_sun)
	RenderingServer.global_shader_parameter_set("sun_direction", sun)
	RenderingServer.global_shader_parameter_set(
		"haze_density", _look.density * (0.16 if _args.get("cam") == "high" else 1.0)
	)
	RenderingServer.global_shader_parameter_set("haze_height", _look.height)
	var sky := Sky.new()
	sky.sky_material = _material(
		"res://shaders/desert_sky.gdshader",
		{
			zenith = _look.zenith,
			middle = _look.middle,
			cloud_light = _look.cloud_light,
			cloud_dark = _look.cloud_dark,
			disc_color = _look.disc,
			clouds = _look.clouds,
			cloud_stretch = _look.stretch,
			stars = _look.stars,
			noise_map = _textures["noise"],
			glow_energy = _look.glow,
			haze_band = _look.band,
		}
	)
	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = _look.ambient
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = _look.exposure * 1.35
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 1.1
	env.adjustment_enabled = true
	env.adjustment_contrast = _look.contrast
	env.adjustment_saturation = _look.saturation
	var world := WorldEnvironment.new()
	world.environment = env
	add_child(world)
	var light := DirectionalLight3D.new()
	light.light_color = _look.sun
	light.light_energy = _look.sun_energy
	light.shadow_enabled = true
	light.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	light.directional_shadow_max_distance = 420.0
	light.directional_shadow_split_1 = 0.035
	light.directional_shadow_split_2 = 0.12
	light.directional_shadow_split_3 = 0.4
	light.shadow_normal_bias = 1.2
	light.shadow_bias = 0.04
	light.shadow_blur = 1.2
	add_child(light)
	light.look_at_from_position(sun, Vector3.ZERO)


func _build_ground(dir: String, meta: Dictionary) -> void:
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = FileAccess.get_file_as_bytes(dir + "/verts.bin").to_vector3_array()
	arrays[Mesh.ARRAY_NORMAL] = (
		FileAccess.get_file_as_bytes(dir + "/normals.bin").to_vector3_array()
	)
	arrays[Mesh.ARRAY_COLOR] = FileAccess.get_file_as_bytes(dir + "/colors.bin").to_color_array()
	arrays[Mesh.ARRAY_INDEX] = FileAccess.get_file_as_bytes(dir + "/index.bin").to_int32_array()
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	mesh.surface_set_material(
		0,
		_material(
			"res://shaders/sand.gdshader",
			{
				sand_light = _four(func(l: Dictionary) -> Color: return l.sand),
				sand_deep = _four(func(l: Dictionary) -> Color: return l.sand_deep),
				clay_color = _four(func(l: Dictionary) -> Color: return l.clay),
				rack_map = _textures["rock"],
				ripple_map = _textures["sand_ripple"],
				grain_map = _textures["sand_grain"],
				clay_map = _textures["clay"],
				noise_map = _textures["noise"],
				track_map = _textures["tracks"],
				track_rect = Vector4(-20, -8, 40, 40),
				wind_angle = deg_to_rad(float(meta["wind"]) - 90.0),
			}
		)
	)
	var ground := MeshInstance3D.new()
	ground.mesh = mesh
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ground)


func _build_nature(meta: Dictionary) -> void:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	doc.append_from_file(_data + "/nature.glb", state)
	var root := doc.generate_scene(state)
	var rock := _material(
		"res://shaders/rock.gdshader",
		{
			dust_color = _four(func(l: Dictionary) -> Color: return l.sand.lerp(l.clay, 0.5)),
			rock_map = _textures["rock"],
			noise_map = _textures["noise"],
		}
	)
	var small := rock.duplicate() as ShaderMaterial
	small.set_shader_parameter("texture_size", 1.6)
	small.set_shader_parameter("band_height", 2.5)
	var grass := _material(
		"res://shaders/plant.gdshader", {albedo = Color("7d5f33"), tip = Color("c9a765")}
	)
	var bush := _material(
		"res://shaders/plant.gdshader", {albedo = Color("4b4227"), tip = Color("85804a")}
	)
	var twig := _material(
		"res://shaders/plant.gdshader", {albedo = Color("4a3627"), tip = Color("5f4836")}
	)
	for item: Array in meta["items"]:
		var source := root.find_child(item[0], true, false) as MeshInstance3D
		var node := MeshInstance3D.new()
		node.mesh = source.mesh
		node.position = Vector3(item[1], item[2], item[3])
		node.scale = Vector3.ONE * float(item[4])
		node.rotation_degrees.y = item[5]
		add_child(node)
		for i in node.mesh.get_surface_count():
			var kind := node.mesh.surface_get_material(i).resource_name
			var mat: Material = {"grass": grass, "bush": bush, "twig": twig}.get(kind, rock)
			var is_small: bool = str(item[0]).begins_with("boulder") or str(item[0]) == "pebble"
			node.set_surface_override_material(i, small if is_small else mat)
	root.queue_free()


func _build_car(meta: Dictionary) -> Node3D:
	var doc := GLTFDocument.new()
	var state := GLTFState.new()
	doc.append_from_file(ProjectSettings.globalize_path("res://vehicles/buggy/buggy.glb"), state)
	var car := doc.generate_scene(state) as Node3D
	add_child(car)
	var up := Vector3(-float(meta["plane"][0]), 1.0, -float(meta["plane"][1])).normalized()
	var yaw := deg_to_rad(float(meta["car_yaw"]))
	var forward := Vector3(sin(yaw), 0, -cos(yaw))
	forward = (forward - up * forward.dot(up)).normalized()
	car.basis = Basis(forward.cross(up), up, -forward)
	car.position = up * -0.035
	var steer := deg_to_rad(-9.0 if float(meta["turn"]) > 0.0 else 9.0)
	for n: Node in car.find_children("*", "MeshInstance3D", true, false):
		var part := n as MeshInstance3D
		if part.name.begins_with("wheel_f"):
			part.rotation.y = steer
		for i in part.mesh.get_surface_count():
			var src := part.mesh.surface_get_material(i) as BaseMaterial3D
			part.set_surface_override_material(i, _car_material(src))
	if _look.lamps > 1.0:
		for x: float in [-0.275, 0.275]:
			var lamp := SpotLight3D.new()
			lamp.light_color = Color("ffe2b0")
			lamp.light_energy = _look.lamps * 0.8
			lamp.spot_range = 45.0
			lamp.spot_angle = 38.0
			lamp.spot_angle_attenuation = 2.5
			lamp.position = Vector3(x, 0.86, -1.6)
			lamp.rotation_degrees.x = -5.0
			car.add_child(lamp)
	return car


func _car_material(src: BaseMaterial3D) -> ShaderMaterial:
	var kind := src.resource_name
	var color := src.albedo_color
	if kind == "paint":
		color = _look.paint
	elif kind == "paint2":
		color = _look.paint2
	var dust: float = _look.dust
	if kind in ["visor", "lamp", "tail"]:
		dust *= 0.25
	return _material(
		"res://shaders/vehicle.gdshader",
		{
			albedo = color,
			roughness = src.roughness,
			metallic = src.metallic,
			dust = dust,
			dust_color = _look.dust_col,
			noise_map = _textures["noise"],
			glow = Color("ffdca0") if kind == "lamp" else Color("ff2408"),
			glow_energy = _look.lamps if kind == "lamp" else (1.6 if kind == "tail" else 0.0),
		}
	)


func _build_dust(car: Node3D, meta: Dictionary) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	var quad := QuadMesh.new()
	quad.material = _material(
		"res://shaders/dust.gdshader",
		{lit_color = _look.puff, shade_color = _look.puff_dark, puff_map = _textures["puff"]}
	)
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_colors = true
	multi.mesh = quad
	var count := int(150 * float(_look.puffs))
	multi.instance_count = count
	var turn := float(meta["turn"])
	var camera_side := 1.0 if _args.get("cam", "chase") == "chase" else 0.0
	var puffs: Array[Dictionary] = []
	for i in count:
		var age := pow(rng.randf(), 1.25)
		var back := 1.35 + age * 9.5
		var side := (
			(-0.8 if i % 2 else 0.8) + turn * back * back + rng.randfn(0.0, 0.10 + age * 0.8)
		)
		var size := 0.55 + age * 3.4 * rng.randf_range(0.7, 1.2)
		var height := 0.12 + size * 0.26 + age * rng.randf() * 1.3
		var drift := Vector3(-1.1, 0, 0.0) * age * 1.6
		var p := car.transform * Vector3(side, height, back) + drift
		var alpha := lerpf(0.75, 0.0, pow(age, 0.75)) * minf(1.0, 0.35 + age * 5.0)
		if camera_side > 0.0:
			alpha *= 1.0 - smoothstep(3.0, 7.5, back) * 0.75
		puffs.append({p = p, s = size, a = alpha, d = back})
	puffs.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.d < b.d)
	for i in count:
		var it := puffs[i]
		var origin: Vector3 = it.p
		multi.set_instance_transform(
			i, Transform3D(Basis().scaled(Vector3.ONE * float(it.s)), origin)
		)
		var ground := (car.transform * Vector3(0, 0, float(it.d))).y
		multi.set_instance_color(i, Color(rng.randf(), (ground + 10.0) / 20.0, 0, it.a))
	var node := MultiMeshInstance3D.new()
	node.multimesh = multi
	add_child(node)


func _place_camera(car: Node3D) -> void:
	var cam := Camera3D.new()
	cam.near = 0.1
	cam.far = 4000.0
	add_child(cam)
	if _args.get("cam", "chase") == "chase":
		cam.fov = 58.0
		cam.position = Vector3(0, 0, 0) + Vector3(0.35, 2.0, 5.5)
		cam.look_at(car.position + Vector3(0, 1.2, -3.0))
	elif _args["cam"] == "high":
		cam.fov = 62.0
		cam.position = Vector3(0, 150, 120)
		cam.look_at(Vector3(0, 0, -330))
	else:
		cam.fov = 40.0
		cam.position = car.transform * Vector3(-4.6, 0, -5.4)
		cam.position.y = maxf(cam.position.y, car.position.y) + 0.95
		cam.look_at(car.position + Vector3(0, 0.95, 0))
	cam.make_current()
