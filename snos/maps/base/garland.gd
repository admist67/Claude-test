class_name Garland
extends Wires
## A string of bulbs. It hangs, swings and tears like any wire, and what is torn off goes dark.

const BULB := 0.034

var _bulbs := MultiMeshInstance3D.new()


func _init(site: Demolition) -> void:
	super(site)
	var ball := SphereMesh.new()
	ball.radius = BULB
	ball.height = BULB * 2.4
	ball.radial_segments = 8
	ball.rings = 4
	ball.material = YardLights._shining(Color(1.0, 0.70, 0.36) * 2.6)
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.mesh = ball
	_bulbs.multimesh = many
	_bulbs.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_bulbs)


func _draw() -> void:
	super()
	var spots := PackedVector3Array()
	for rope in _ropes:
		if rope.gone or not (rope.ends[0].held and rope.ends[1].held):
			continue
		for i in POINTS - 1:
			spots.append(rope.now[i].lerp(rope.now[i + 1], 0.5) + Vector3.DOWN * BULB)
	_bulbs.multimesh.instance_count = spots.size()
	for i in spots.size():
		_bulbs.multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, spots[i]))
