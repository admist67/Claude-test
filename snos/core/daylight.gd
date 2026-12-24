class_name Daylight
extends Node3D
## Sun, sky, haze and the colours of everything that grows, taken from one look.

@onready var _sun: DirectionalLight3D = $Sun
@onready var _environment: Environment = ($Environment as WorldEnvironment).environment


func apply(look: Dictionary, ground: ShaderMaterial) -> void:
	_sun.rotation = Vector3(-deg_to_rad(look.elevation), PI - deg_to_rad(look.azimuth), 0)
	_sun.light_color = look.sun
	_sun.light_energy = look.energy
	var sky: ShaderMaterial = _environment.sky.sky_material
	for key: String in ["zenith", "middle", "horizon", "glow", "cloud_light", "cloud_dark"]:
		sky.set_shader_parameter(key, look[key])
	sky.set_shader_parameter("forest_color", look.forest)
	sky.set_shader_parameter("rainbow", look.get("rainbow", 0.0))
	var clouds: String = look.get("clouds", "clouds")
	sky.set_shader_parameter("clouds", load(SurfaceLibrary.TEXTURES + clouds + ".webp"))
	_environment.ambient_light_energy = look.ambient
	_environment.fog_light_color = look.fog
	_environment.fog_density = look.fog_density
	_environment.fog_sun_scatter = look.scatter
	_environment.tonemap_exposure = look.exposure
	_environment.adjustment_contrast = look.contrast
	_environment.adjustment_saturation = look.saturation
	for key: String in ["leaf_a", "leaf_b", "sun_glow", "grass_low", "grass_high", "wetness"]:
		var value: Variant = look[key]
		# Colour globals reach the shader as they are, without the usual sRGB conversion.
		if value is Color:
			value = (value as Color).srgb_to_linear()
		RenderingServer.global_shader_parameter_set(key, value)
	ground.set_shader_parameter("turf_tint", look.turf)
	ground.set_shader_parameter("dirt_tint", look.dirt)
	ground.set_shader_parameter("litter", look.litter)
