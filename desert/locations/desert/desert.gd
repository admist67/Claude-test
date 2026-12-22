class_name Desert
extends Node3D
## The desert location: ground, landmarks, plants and air around one eye.

enum Quality { LOW, MEDIUM, HIGH }

const DATA := "res://locations/desert/data/"
const TEXTURES := "res://locations/desert/textures/"
const PLANTS := {
	"grass": [Color("7d5f33"), Color("c9a765")],
	"bush": [Color("4b4227"), Color("85804a")],
	"twig": [Color("4a3627"), Color("5f4836")],
}
## Render scale, MSAA, glow, terrain detail, plant cells around the eye. No shadow maps: the sun
## never moves, so the shadows of dunes and rocks are baked and the vehicle brings its own.
const LEVELS := {
	Quality.LOW: [0.6, Viewport.MSAA_DISABLED, false, 2.7, 1],
	Quality.MEDIUM: [0.8, Viewport.MSAA_2X, true, 3.0, 2],
	Quality.HIGH: [1.0, Viewport.MSAA_4X, true, 4.0, 2],
}

@export var biomes: Array[Biome] = []

var ground: GroundMap
var views: Array = []
var sun_direction := Vector3.UP

var _shade: Texture2D
var _materials: Array[ShaderMaterial] = []

@onready var _terrain: DesertTerrain = $Terrain
@onready var _air: DesertAir = $Air
@onready var _scatter: DesertScatter = $Scatter
@onready var _solid: DesertSolid = $Solid


func _ready() -> void:
	var height: Texture2D = load(DATA + "height.png")
	var surface: Texture2D = load(DATA + "surface.png")
	var weights: Texture2D = load(DATA + "biomes.png")
	_shade = surface
	ground = GroundMap.new(height.get_image(), surface.get_image(), weights.get_image())
	ground.biomes = biomes
	ground.shade_map = surface
	var places: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA + "places.json"))
	views = places["views"]
	var sun: Array = places["sun"]
	_air.biomes = biomes
	sun_direction = Vector3(sun[0], sun[1], sun[2]).normalized()
	_air.setup(sun_direction, _texture("noise"))
	_terrain.material = _ground_material(
		{height_map = height, relief_map = load(DATA + "relief.png"), surface_map = surface},
		weights
	)
	_build_landmarks(places["rocks"], weights)


## Call every frame with the camera position.
func focus(at: Vector3) -> void:
	_terrain.focus(at, at.y - ground.height(at.x, at.z))
	_scatter.focus(at)
	_air.follow(ground.weights(at.x, at.z))


## Keeps solid ground and stones around a moving body; call every physics frame.
func support(at: Vector3) -> void:
	_solid.focus(at)


## Everything lit by the sun gets the picture of the vehicle's shadow.
func receive_shadow(map: Texture2D) -> void:
	for m in _materials:
		m.set_shader_parameter("vehicle_soft", map)


func apply_quality(quality: Quality) -> void:
	var level: Array = LEVELS[quality]
	var viewport := get_viewport()
	viewport.scaling_3d_scale = level[0]
	viewport.msaa_3d = level[1]
	_air.environment.glow_enabled = level[2]
	_terrain.detail = level[3]
	_scatter.radius = level[4]
	_scatter.reset()


func _texture(file: String) -> Texture2D:
	return load(TEXTURES + file + ".png")


func _ground_material(maps: Dictionary, weights: Texture2D) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/sand.gdshader")
	for key: String in maps:
		m.set_shader_parameter(key, maps[key])
	m.set_shader_parameter("rock_map", _texture("rock"))
	m.set_shader_parameter("ripple_map", _texture("sand_ripple"))
	m.set_shader_parameter("grain_map", _texture("sand_grain"))
	m.set_shader_parameter("clay_map", _texture("clay"))
	m.set_shader_parameter("noise_map", _texture("noise"))
	m.set_shader_parameter("sand_light", Biome.colors(biomes, &"sand"))
	m.set_shader_parameter("sand_deep", Biome.colors(biomes, &"sand_deep"))
	m.set_shader_parameter("clay_color", Biome.colors(biomes, &"clay"))
	_set_biomes(m, weights)
	_materials.append(m)
	return m


func _rock_material(weights: Texture2D) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/rock.gdshader")
	m.set_shader_parameter("rock_map", _texture("rock"))
	m.set_shader_parameter("noise_map", _texture("noise"))
	m.set_shader_parameter("dust_color", Biome.colors(biomes, &"sand"))
	_set_biomes(m, weights)
	return m


func _set_biomes(m: ShaderMaterial, weights: Texture2D) -> void:
	var half := GroundMap.HALF
	m.set_shader_parameter("biome_map", weights)
	m.set_shader_parameter("biome_rect", Vector4(-half, -half, half * 2.0, half * 2.0))
	m.set_shader_parameter("band_a", Biome.colors(biomes, &"rock"))
	m.set_shader_parameter("band_b", Biome.colors(biomes, &"rock_light"))
	m.set_shader_parameter("band_c", Biome.colors(biomes, &"rock_dark"))


func _build_landmarks(rocks: Array, weights: Texture2D) -> void:
	var source: Node = preload("res://locations/desert/models/nature.glb").instantiate()
	var big := _rock_material(weights)
	var small := big.duplicate() as ShaderMaterial
	small.set_shader_parameter("texture_size", 1.6)
	small.set_shader_parameter("band_height", 2.5)
	small.set_shader_parameter("in_shade", true)
	small.set_shader_parameter("shade_map", _shade)
	big.set_shader_parameter("height_map", load(DATA + "height.png"))
	big.set_shader_parameter("sun_map", load(DATA + "landmark_sun.png"))
	_materials.append_array([big, small])
	var plants: Dictionary[String, Material] = {}
	for kind: String in PLANTS:
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/plant.gdshader")
		m.set_shader_parameter("albedo", PLANTS[kind][0])
		m.set_shader_parameter("tip", PLANTS[kind][1])
		m.set_shader_parameter("shade_map", _shade)
		plants[kind] = m
		_materials.append(m)
	_solid.ground = ground
	var meshes: Dictionary[StringName, Mesh] = {}
	for node: MeshInstance3D in source.find_children("*", "MeshInstance3D", true, false):
		for i in node.mesh.get_surface_count():
			var kind := node.mesh.surface_get_material(i).resource_name
			var rock := small if node.name.begins_with("boulder") else big
			node.mesh.surface_set_material(i, plants.get(kind, rock))
		meshes[node.name] = node.mesh
	source.free()
	var first := 0
	for rock: Dictionary in rocks:
		var node := MeshInstance3D.new()
		node.mesh = meshes[StringName(rock["name"])]
		node.position = Vector3(rock["at"][0], rock["at"][1], rock["at"][2])
		node.rotation_degrees.y = rock["yaw"]
		node.scale = Vector3.ONE * float(rock["scale"])
		add_child(node)
		node.set_instance_shader_parameter("sun_first", first)
		first += (node.mesh as ArrayMesh).surface_get_array_len(0)
		_solid.add_landmark(node)
		_scatter.add_foot(node)
	_scatter.meshes = meshes
	_scatter.sun = sun_direction
	_scatter.setup(_shade, _texture("noise"))
	_scatter.ground = ground
	_scatter.biomes = biomes
	_solid.stone = meshes[&"boulder_b"].create_convex_shape(true, true)
	_scatter.solid = _solid
