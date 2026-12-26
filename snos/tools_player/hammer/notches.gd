class_name Notches
extends Scars
## What an axe leaves in the trunk of a tree: a notch that grows with every blow near it.

const NEAR := 0.35
## How high a notch is at first and how much each blow adds, metres.
const HIGH := Vector2(0.10, 0.045)


func _init() -> void:
	var look := ShaderMaterial.new()
	look.shader = preload("res://tools_player/hammer/notch.gdshader")
	super(_bent_sheet(), look, 12)


func deepen(spot: Dictionary) -> void:
	var number := near(spot, NEAR)
	var blows := 1
	if number >= 0:
		spot = spot_of(number)
		blows = spot.blows + 1
	spot.blows = blows
	var middle: Vector3 = spot.structure.center[spot.shard]
	var out := ((spot.point as Vector3) - middle) * Vector3(1, 0, 1)
	var wide := out.length() * 1.02
	var side := Vector3.UP.cross(out.normalized())
	var turned := Basis(
		side * wide, Vector3.UP * (HIGH.x + HIGH.y * blows), out.normalized() * wide
	)
	var at := Transform3D(turned, (spot.point as Vector3) - out)
	if number < 0:
		put(spot, at)
	else:
		change(number, spot, at)


## A piece of the skin of a cylinder, as high as wide, that looks along +Z.
static func _bent_sheet() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in 13:
		var turn := lerpf(-1.15, 1.15, i / 12.0)
		var out := Vector3(sin(turn), 0, cos(turn))
		for down: int in [1, 0]:
			tool.set_normal(out)
			tool.set_uv(Vector2(i / 12.0, down))
			tool.add_vertex(out + Vector3.UP * (0.5 - down))
	return tool.commit()
