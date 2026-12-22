class_name VehicleLook
extends RefCounted
## Dresses a vehicle model: paint, desert dust and lamps.

const NOISE := preload("res://locations/desert/textures/noise.png")
const SHADER := preload("res://shaders/vehicle.gdshader")
const GLASS: Array[String] = ["visor", "lamp", "tail"]
const GLOW: Dictionary[String, float] = {"lamp": 0.6, "tail": 1.2}


static func dress(car: Node3D, paint: Paint, dust_color: Color) -> void:
	for part: MeshInstance3D in car.find_children("*", "MeshInstance3D", true, false):
		var role: int = {"suspension": 1, "driver": 2}.get(String(part.name), 0)
		for i in part.mesh.get_surface_count():
			var source := part.mesh.surface_get_material(i) as BaseMaterial3D
			var kind := source.resource_name
			var m := part.get_surface_override_material(i) as ShaderMaterial
			if m == null:
				m = ShaderMaterial.new()
				m.shader = SHADER
				part.set_surface_override_material(i, m)
			var color: Color = source.albedo_color
			if kind == "paint":
				color = paint.main
			elif kind == "paint2":
				color = paint.stripe
			m.set_shader_parameter("albedo", color)
			m.set_shader_parameter("roughness", source.roughness)
			m.set_shader_parameter("metallic", source.metallic)
			m.set_shader_parameter("dust", paint.dust * (0.25 if kind in GLASS else 1.0))
			m.set_shader_parameter("dust_color", dust_color)
			m.set_shader_parameter("noise_map", NOISE)
			m.set_shader_parameter("glow", Color("ffdca0") if kind == "lamp" else Color("ff2408"))
			m.set_shader_parameter("glow_energy", GLOW.get(kind, 0.0))
			m.set_shader_parameter("role", role)


## The dust layer slowly takes the colour of the ground around.
static func tint(car: Node3D, dust_color: Color) -> void:
	for part: MeshInstance3D in car.find_children("*", "MeshInstance3D", true, false):
		for i in part.mesh.get_surface_count():
			var m := part.get_surface_override_material(i) as ShaderMaterial
			m.set_shader_parameter("dust_color", dust_color)
