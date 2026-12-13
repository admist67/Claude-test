class_name SkidMarks extends MultiMeshInstance3D
## Ring buffer of dark quads lying on the road.

const COUNT := 900
var _next := 0


func _ready() -> void:
	var mesh := PlaneMesh.new()
	mesh.size = Vector2(0.32, 0.75)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.05, 0.05, 0.05, 0.55)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mesh.material = mat
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = mesh
	multimesh.instance_count = COUNT
	multimesh.visible_instance_count = 0
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func add(pos: Vector3, yaw: float) -> void:
	var xf := Transform3D(Basis(Vector3.UP, yaw), Vector3(pos.x, 0.05, pos.z))
	multimesh.set_instance_transform(_next, xf)
	_next = (_next + 1) % COUNT
	multimesh.visible_instance_count = maxi(multimesh.visible_instance_count, mini(_next if _next > 0 else COUNT, COUNT))
