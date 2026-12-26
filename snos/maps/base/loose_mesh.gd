class_name LooseMesh
extends Mesh
## Arrays that SurfaceTool.append_from() takes for a mesh. They never go to the graphics chip, and
## nobody has to ask it to give them back.

var arrays: Array[Array] = []


func _get_surface_count() -> int:
	return arrays.size()


func _surface_get_arrays(index: int) -> Array:
	return arrays[index]


func _surface_get_primitive_type(_index: int) -> int:
	return Mesh.PRIMITIVE_TRIANGLES


func _surface_get_format(_index: int) -> int:
	return (
		Mesh.ARRAY_FORMAT_VERTEX
		| Mesh.ARRAY_FORMAT_NORMAL
		| Mesh.ARRAY_FORMAT_TANGENT
		| Mesh.ARRAY_FORMAT_COLOR
		| Mesh.ARRAY_FORMAT_TEX_UV
		| Mesh.ARRAY_FORMAT_INDEX
	)
