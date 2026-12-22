class_name VehicleLook
extends RefCounted
## Dresses a vehicle model: paint, worn edges, desert dust and lamps. One material per moving kind
## of part, so a whole vehicle is a handful of draws.

const NOISE := preload("res://locations/desert/textures/noise.png")
const SHADER := preload("res://shaders/vehicle.gdshader")
const COLUMNS := 24
const DUST: Dictionary[String, float] = {"visor": 0.2, "lamp": 0.2, "tail": 0.2, "helmet": 0.5}
const PAINTED: Array[String] = ["paint", "paint2", "can", "frame"]
const ROLES: Dictionary[String, int] = {"suspension": 1, "driver": 2}
const LAMP := Color(1.0, 0.78, 0.42) * 0.7
const TAIL := Color(1.0, 0.03, 0.005) * 1.1

var _palette: VehiclePalette
var _materials: Dictionary[int, ShaderMaterial] = {}


func _init(model: Node3D, palette: VehiclePalette) -> void:
	_palette = palette
	for part: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var role := role_of(part)
		if not _materials.has(role):
			var m := ShaderMaterial.new()
			m.shader = SHADER
			m.set_shader_parameter("noise_map", NOISE)
			m.set_shader_parameter("role", role)
			_materials[role] = m
		part.material_override = _materials[role]


static func role_of(part: Node) -> int:
	return ROLES.get(String(part.name), 0)


func dress(paint: Paint) -> void:
	var colors := PackedColorArray()
	var traits := PackedVector4Array()
	var glows := PackedVector4Array()
	for list: Variant in [colors, traits, glows]:
		list.resize(COLUMNS)
	for i in _palette.names.size():
		var kind := _palette.names[i]
		colors[i] = {"paint": paint.main, "paint2": paint.stripe}.get(kind, _palette.colors[i])
		traits[i] = Vector4(
			_palette.roughness[i],
			_palette.metallic[i],
			paint.dust * DUST.get(kind, 1.0),
			1.0 if kind in PAINTED else 0.0
		)
		if kind == "lamp":
			glows[i] = Vector4(LAMP.r, LAMP.g, LAMP.b, 0.0)
		elif kind == "tail":
			glows[i] = Vector4(TAIL.r, TAIL.g, TAIL.b, 1.0)
	put("colors", colors)
	put("traits", traits)
	put("glows", glows)


func put(key: StringName, value: Variant) -> void:
	for m: ShaderMaterial in _materials.values():
		m.set_shader_parameter(key, value)
