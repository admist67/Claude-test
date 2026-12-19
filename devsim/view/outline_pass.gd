extends MeshInstance3D
## Full-screen ink pass: the line keeps one visual width on any screen (1.5 px at 720 px).

@export var px_at_720 := 1.5


func _ready() -> void:
	get_viewport().size_changed.connect(_fit)
	_fit()


func _fit() -> void:
	var h := float(get_viewport().size.y)
	var mat := mesh.surface_get_material(0) as ShaderMaterial
	mat.set_shader_parameter("thickness", maxf(1.0, px_at_720 * h / 720.0))
