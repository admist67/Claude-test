class_name DesertAir
extends Node3D
## Sky, haze and sunlight. Follows the biome weights around the eye, so the air changes on the way.

const NOTICEABLE := 0.004
const SKY := {
	zenith = &"zenith",
	middle = &"middle",
	cloud_light = &"cloud_light",
	cloud_dark = &"cloud_dark",
	disc_color = &"disc",
	clouds = &"clouds",
	cloud_stretch = &"cloud_stretch",
	stars = &"stars",
	glow_energy = &"sun_glow",
	haze_band = &"haze_band",
}

var biomes: Array[Biome] = []

var _weights := PackedFloat32Array([-1.0, 0.0, 0.0, 0.0])
var _sky := ShaderMaterial.new()

@onready var environment: Environment = $World.environment
@onready var sun: DirectionalLight3D = $Sun


func setup(direction: Vector3, noise: Texture2D) -> void:
	_sky.shader = preload("res://shaders/desert_sky.gdshader")
	_sky.set_shader_parameter("noise_map", noise)
	environment.sky.sky_material = _sky
	sun.look_at_from_position(direction, Vector3.ZERO)
	RenderingServer.global_shader_parameter_set("sun_direction", direction)


func follow(weights: PackedFloat32Array) -> void:
	var change := 0.0
	for i in weights.size():
		change = maxf(change, absf(weights[i] - _weights[i]))
	if change < NOTICEABLE:
		return
	_weights = weights
	for key: String in SKY:
		_sky.set_shader_parameter(key, _mix(SKY[key]))
	RenderingServer.global_shader_parameter_set("haze_color", _mix(&"haze"))
	RenderingServer.global_shader_parameter_set("haze_sun_color", _mix(&"haze_sun"))
	RenderingServer.global_shader_parameter_set("haze_density", _mix(&"haze_density"))
	RenderingServer.global_shader_parameter_set("haze_height", _mix(&"haze_height"))
	sun.light_color = _mix(&"sun")
	sun.light_energy = _mix(&"sun_energy")
	environment.ambient_light_energy = _mix(&"ambient")
	environment.tonemap_exposure = float(_mix(&"exposure")) * 1.35
	environment.adjustment_contrast = _mix(&"contrast")
	environment.adjustment_saturation = _mix(&"saturation")


func _mix(property: StringName) -> Variant:
	return Biome.mix(biomes, _weights, property)
