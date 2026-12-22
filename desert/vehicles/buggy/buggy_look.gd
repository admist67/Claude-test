class_name BuggyLook
extends RefCounted
## Dresses the buggy model: paint, desert dust and lamps.


static func dress(
	car: Node3D, paint: Color, stripe: Color, dust: float, dust_color: Color, lamps := 0.6
) -> void:
	for part: MeshInstance3D in car.find_children("*", "MeshInstance3D", true, false):
		for i in part.mesh.get_surface_count():
			var source := part.mesh.surface_get_material(i) as BaseMaterial3D
			var kind := source.resource_name
			var m := ShaderMaterial.new()
			m.shader = preload("res://shaders/vehicle.gdshader")
			var color: Color = {"paint": paint, "paint2": stripe}.get(kind, source.albedo_color)
			var is_lit := kind in ["visor", "lamp", "tail"]
			var glow: float = {"lamp": lamps, "tail": 1.2}.get(kind, 0.0)
			m.set_shader_parameter("albedo", color)
			m.set_shader_parameter("roughness", source.roughness)
			m.set_shader_parameter("metallic", source.metallic)
			m.set_shader_parameter("dust", dust * (0.25 if is_lit else 1.0))
			m.set_shader_parameter("dust_color", dust_color)
			m.set_shader_parameter(
				"noise_map", preload("res://locations/desert/textures/noise.png")
			)
			m.set_shader_parameter("glow", Color("ffdca0") if kind == "lamp" else Color("ff2408"))
			m.set_shader_parameter("glow_energy", glow)
			part.set_surface_override_material(i, m)
