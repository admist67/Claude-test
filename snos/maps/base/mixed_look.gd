class_name MixedLook
extends RefCounted
## One material for all solids that share a shader and their textures. What sets them apart (tint,
## scale and so on) stands in tables, and the second UV of a corner says which line is its own.

## Lines in a table; surface.gdshaderinc is given the same number.
const MANY := 48
## What a look has unless it says otherwise, as in surface.gdshaderinc.
const USUAL := {
	"tint": Color.WHITE,
	"saturation": 1.0,
	"uv_scale": 1.0,
	"bump": 1.0,
	"metal": 0.0,
	"splash": 0.45,
	"cast_metal": 0.0,
	"enamel": 0.0,
}

static var _all: Dictionary[String, MixedLook] = {}
static var _shaders: Dictionary[Shader, Shader] = {}

var material := ShaderMaterial.new()
var _known: Array[Material] = []
var _tints := PackedVector4Array()
var _ways := PackedVector4Array()
var _shines := PackedVector2Array()


## The one that this look goes into, or null if it has to stay alone.
static func of(look: Material) -> MixedLook:
	var solid := look as ShaderMaterial
	if solid == null or solid.get_shader_parameter("tint") == null:
		return null
	var picture: Texture2D = solid.get_shader_parameter("albedo_map")
	var key := solid.shader.resource_path + picture.resource_path
	if not _all.has(key):
		_all[key] = MixedLook.new(solid)
	var mix := _all[key]
	return mix if mix._known.size() < MANY or look in mix._known else null


func _init(like: ShaderMaterial) -> void:
	material.shader = _shader(like.shader)
	for map: String in ["albedo_map", "normal_map", "orm_map"]:
		material.set_shader_parameter(map, like.get_shader_parameter(map))
	_tints.resize(MANY)
	_ways.resize(MANY)
	_shines.resize(MANY)


## The line of a look; a new one is written down.
func number(look: ShaderMaterial) -> int:
	var line := _known.find(look)
	if line >= 0:
		return line
	line = _known.size()
	_known.append(look)
	var tint := (_value(look, "tint") as Color).srgb_to_linear()
	_tints[line] = Vector4(tint.r, tint.g, tint.b, _value(look, "saturation"))
	_ways[line] = Vector4(
		_value(look, "uv_scale"),
		_value(look, "bump"),
		_value(look, "metal"),
		_value(look, "splash")
	)
	_shines[line] = Vector2(_value(look, "cast_metal"), _value(look, "enamel"))
	material.set_shader_parameter("tints", _tints)
	material.set_shader_parameter("ways", _ways)
	material.set_shader_parameter("shines", _shines)
	return line


static func _value(look: ShaderMaterial, title: String) -> Variant:
	var value: Variant = look.get_shader_parameter(title)
	return USUAL[title] if value == null else value


## The same shader, told to look into the tables.
static func _shader(plain: Shader) -> Shader:
	if not _shaders.has(plain):
		var made := Shader.new()
		made.code = plain.code.replace("#include", "#define MANY %d\n#include" % MANY)
		_shaders[plain] = made
	return _shaders[plain]
