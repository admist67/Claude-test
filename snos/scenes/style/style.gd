extends Node3D
## The village corner used to choose the look: same models, different light, weather and season.

const MODELS := "res://maps/village/style/"
const TEXTURES := "res://materials/textures/"
## GLB material name -> texture set, tint, saturation, extra shader parameters.
const SURFACES := {
	"brick": ["brick", Color(0.92, 0.88, 0.85), 0.85, {}],
	"brick_core": ["brick_core", Color(0.95, 0.9, 0.86), 0.9, {}],
	"plaster": ["plaster", Color(0.86, 0.88, 0.80), 0.9, {}],
	"wallpaper": ["plaster", Color(0.62, 0.76, 0.62), 0.9, {}],
	"concrete": ["concrete", Color(0.95, 0.94, 0.9), 1.0, {}],
	"log": ["wood_old", Color(1.0, 0.9, 0.78), 1.1, {}],
	"wood_old": ["wood_old", Color(0.85, 0.80, 0.74), 0.8, {}],
	"fence": ["wood_old", Color(1.05, 1.02, 0.98), 0.6, {}],
	"wood_raw": ["wood_raw", Color(1, 1, 1), 0.95, {"splash": 0.0}],
	"wood_end": ["wood_end", Color(1.1, 1.05, 1.0), 0.9, {}],
	"wood_fresh_end": ["wood_end", Color(1.5, 1.35, 1.1), 1.0, {}],
	"bark": ["bark", Color(1.1, 1.05, 1.0), 0.9, {}],
	"paint_white": ["paint", Color(0.92, 0.90, 0.84), 1.0, {}],
	"paint_blue": ["paint", Color(0.36, 0.56, 0.68), 1.0, {}],
	"slate": ["slate", Color(1.0, 0.98, 0.95), 0.9, {}],
	"rust": ["rust", Color(1, 1, 1), 0.85, {"metal": 0.12}],
	"rebar": ["rust", Color(0.55, 0.42, 0.36), 1.0, {}],
	"zinc": ["concrete", Color(0.9, 0.95, 1.0), 0.5, {"metal": 0.1}],
	"cloth": ["concrete", Color(0.80, 0.62, 0.55), 1.0, {}],
	"steel": ["concrete", Color(0.62, 0.63, 0.66), 0.4, {"splash": 0.0, "uv_scale": 3.0}],
}
const TREES := [
	# kind, x, z, scale, turn
	[0, -15.5, -21.0, 1.0, 10.0],
	[1, -11.0, -29.0, 1.0, 80.0],
	[0, -3.8, -30.0, 0.95, 200.0],
	[2, -12.6, -6.4, 0.9, 30.0],
	[1, 17.5, -31.0, 1.05, 140.0],
	[0, 6.5, -36.0, 1.1, 300.0],
	[2, 14.5, -8.5, 0.85, 250.0],
	[1, 24.0, -26.0, 1.0, 20.0],
	[0, -23.0, -33.0, 1.15, 160.0],
	[1, 11.5, -47.0, 1.1, 60.0],
	[0, -17.0, -46.0, 1.2, 220.0],
	[2, 3.8, -20.5, 0.7, 120.0],
	[1, -31.0, -52.0, 1.2, 15.0],
	[0, -40.0, -44.0, 1.2, 95.0],
	[2, -27.0, -24.0, 1.1, 45.0],
	[1, 31.0, -48.0, 1.2, 75.0],
	[0, 40.0, -40.0, 1.25, 33.0],
	[2, 28.0, -17.0, 1.0, 190.0],
	[1, 3.0, -62.0, 1.1, 130.0],
	[0, -8.0, -64.0, 1.2, 260.0],
	[1, 20.0, -66.0, 1.3, 5.0],
]
## Young growth around the walls: a small tree sunk into the ground reads as a bush.
const BUSHES := [
	[-4.0, -17.5, 0.42, 20.0],
	[-11.6, -9.6, 0.5, 100.0],
	[13.0, -11.2, 0.5, 200.0],
	[12.0, -20.0, 0.55, 310.0],
	[5.2, -22.5, 0.5, 70.0],
	[-13.0, -15.0, 0.6, 150.0],
	[-3.6, -24.0, 0.45, 260.0],
	[16.5, -14.0, 0.45, 15.0],
	[-18.0, -13.0, 0.6, 85.0],
	[20.0, -19.0, 0.6, 140.0],
	[9.6, -9.9, 0.3, 40.0],
]

@export var variant := 0

var _materials: Dictionary[String, Material] = {}


func _ready() -> void:
	_build_materials()
	_place(MODELS + "style_village.glb", Transform3D.IDENTITY)
	for t: Array in TREES:
		var turn := Basis(Vector3.UP, deg_to_rad(t[4])).scaled(Vector3.ONE * t[3])
		_place(MODELS + "tree_%d.glb" % t[0], Transform3D(turn, Vector3(t[1], 0, t[2])))
	for b: Array in BUSHES:
		var turn := Basis(Vector3.UP, deg_to_rad(b[3])).scaled(Vector3(1.25, 0.85, 1.25) * b[2])
		_place(MODELS + "tree_2.glb", Transform3D(turn, Vector3(b[0], -3.0 * b[2], b[1])))
	_place_ground()
	_sow("grass_0.glb", 5600, 1.0)
	_sow("grass_1.glb", 1900, 0.8)
	apply(variant)
	hold(MODELS + "sledgehammer.glb")


func apply(index: int) -> void:
	var look := StyleVariants.ALL[index]
	var sun: DirectionalLight3D = $Sun
	sun.rotation = Vector3(-deg_to_rad(look.elevation), PI - deg_to_rad(look.azimuth), 0)
	sun.light_color = look.sun
	sun.light_energy = look.energy
	var env: Environment = $Environment.environment
	var sky: ShaderMaterial = env.sky.sky_material
	for key: String in [
		"zenith", "middle", "horizon", "glow", "cloud_light", "cloud_dark", "cover"
	]:
		sky.set_shader_parameter(key, look[key])
	sky.set_shader_parameter("forest_color", look.forest)
	env.ambient_light_energy = look.ambient
	env.fog_light_color = look.fog
	env.fog_density = look.fog_density
	env.fog_sun_scatter = look.scatter
	env.tonemap_exposure = look.exposure
	env.adjustment_contrast = look.contrast
	env.adjustment_saturation = look.saturation
	for key: String in ["leaf_a", "leaf_b", "sun_glow", "grass_low", "grass_high", "wetness"]:
		var value: Variant = look[key]
		# Colour globals reach the shader as they are, without the usual sRGB conversion.
		if value is Color:
			value = (value as Color).srgb_to_linear()
		RenderingServer.global_shader_parameter_set(key, value)
	var ground: ShaderMaterial = _materials["ground"]
	ground.set_shader_parameter("turf_tint", look.turf)
	ground.set_shader_parameter("dirt_tint", look.dirt)
	ground.set_shader_parameter("litter", look.litter)


func hold(tool_path: String) -> void:
	var tool_node := _place(tool_path, Transform3D.IDENTITY)
	tool_node.reparent($Camera, false)
	tool_node.transform = Transform3D(
		Basis.from_euler(Vector3(deg_to_rad(-30), deg_to_rad(38), deg_to_rad(6))),
		Vector3(0.50, -0.86, -0.78)
	)


func _build_materials() -> void:
	var shader: Shader = load("res://materials/surface.gdshader")
	for key: String in SURFACES:
		var spec: Array = SURFACES[key]
		var material := ShaderMaterial.new()
		material.shader = shader
		_set_maps(material, spec[0], "albedo_map", "normal_map", "orm_map")
		material.set_shader_parameter("tint", spec[1])
		material.set_shader_parameter("saturation", spec[2])
		for extra: String in spec[3]:
			material.set_shader_parameter(extra, spec[3][extra])
		_materials[key] = material
	var ground := ShaderMaterial.new()
	ground.shader = load("res://materials/ground.gdshader")
	_set_maps(ground, "turf", "turf_map", "turf_normal", "")
	_set_maps(ground, "dirt", "dirt_map", "dirt_normal", "dirt_orm")
	_materials["ground"] = ground
	var leaves := ShaderMaterial.new()
	leaves.shader = load("res://materials/foliage.gdshader")
	leaves.set_shader_parameter("albedo_map", load(TEXTURES + "leaves_a.webp"))
	_materials["leaves"] = leaves
	var grass := ShaderMaterial.new()
	grass.shader = load("res://materials/grass.gdshader")
	_materials["grass"] = grass
	_materials["glass"] = _plain(Color(0.10, 0.13, 0.14, 0.72), 0.04)
	_materials["wire"] = _plain(Color(0.03, 0.03, 0.03), 0.7)
	_materials["ceramic"] = _plain(Color(0.75, 0.74, 0.70), 0.25)


func _plain(color: Color, roughness: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	if color.a < 1.0:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	return material


func _set_maps(material: ShaderMaterial, texture: String, a: String, n: String, r: String) -> void:
	material.set_shader_parameter(a, load(TEXTURES + texture + "_a.webp"))
	material.set_shader_parameter(n, load(TEXTURES + texture + "_n.webp"))
	if r:
		material.set_shader_parameter(r, load(TEXTURES + texture + "_r.webp"))


func _place(path: String, at: Transform3D) -> Node3D:
	var node: Node3D = load(path).instantiate()
	node.transform = at
	add_child(node)
	for mesh: MeshInstance3D in node.find_children("*", "MeshInstance3D", true, false):
		_dress(mesh.mesh)
	return node


func _dress(mesh: Mesh) -> void:
	for i in mesh.get_surface_count():
		var current := mesh.surface_get_material(i)
		if current and _materials.has(current.resource_name):
			mesh.surface_set_material(i, _materials[current.resource_name])


func _place_ground() -> void:
	var ground := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(400, 400)
	plane.material = _materials["ground"]
	ground.mesh = plane
	add_child(ground)


func _road_axis(z: float) -> float:
	return -0.35 + 0.9 * sin(z * 0.055 + 0.4) - 0.36


func _sow(model: String, count: int, density_bias: float) -> void:
	var source: Node3D = load(MODELS + model).instantiate()
	var mesh := (source.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	_dress(mesh)
	source.free()
	var random := RandomNumberGenerator.new()
	random.seed = hash(model)
	var clumps := FastNoiseLite.new()
	clumps.frequency = 0.16
	var spots: Array[Transform3D] = []
	while spots.size() < count:
		var far := 1.2 + 46.0 * pow(random.randf(), 1.5)
		var angle := random.randf_range(-1.05, 1.05)
		var p := Vector3(sin(angle) * far, 0, -cos(angle) * far)
		var off := absf(p.x - _road_axis(p.z))
		var middle := off < 0.35 and random.randf() < 0.35
		if (off < 1.45 and not middle) or _inside_building(p):
			continue
		if clumps.get_noise_2d(p.x, p.z) + random.randf_range(-0.35, 0.55) * density_bias < 0.0:
			continue
		var size := random.randf_range(0.6, 1.25) * (0.45 if middle else 1.0)
		var turn := Basis(Vector3.UP, random.randf() * TAU).scaled(
			Vector3(size, size * random.randf_range(0.7, 1.2), size)
		)
		spots.append(Transform3D(turn, p))
	var field := MultiMesh.new()
	field.transform_format = MultiMesh.TRANSFORM_3D
	field.mesh = mesh
	field.instance_count = count
	for i in count:
		field.set_instance_transform(i, spots[i])
	var node := MultiMeshInstance3D.new()
	node.multimesh = field
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


func _inside_building(p: Vector3) -> bool:
	var hut := (p - Vector3(-7.6, 0, -13.5)).rotated(Vector3.UP, -deg_to_rad(12))
	var brick := (p - Vector3(8.6, 0, -17.5)).rotated(Vector3.UP, deg_to_rad(14))
	return (
		(absf(hut.x) < 2.9 and absf(hut.z) < 3.4) or (absf(brick.x) < 4.1 and absf(brick.z) < 4.6)
	)
