class_name CityView
extends MeshInstance3D
## The town beyond the fence, never reached: blocks of flats with lights in the windows, two cranes
## on another site, a mast with red lamps, the street with its lanterns. One mesh, no colliders.

const LOOK := preload("res://maps/site/city.gdshader")
const FLOOR := 2.9
const ROOM := 3.2
const PAINTS: Array[Color] = [
	Color(0.30, 0.28, 0.27),
	Color(0.25, 0.26, 0.29),
	Color(0.32, 0.27, 0.24),
	Color(0.23, 0.25, 0.30),
	Color(0.28, 0.22, 0.21),
]
const ROOF := Color(0.10, 0.10, 0.11)
const STEEL := Color(0.20, 0.17, 0.13)
const RED := Color(1.0, 0.12, 0.07)
const LANTERN := Color(1.0, 0.70, 0.34)
## Not on a wall: the shader draws no windows there.
const BLANK := 1000.0
## Blocks: x, z of the middle, degrees, rooms along, rooms across, floors.
const BLOCKS := [
	# A quarter of panel houses behind the northern fence.
	[-74, -104, 12, 24, 4, 9],
	[-34, -122, 2, 30, 4, 9],
	[14, -116, -4, 9, 5, 16],
	[36, -118, -4, 9, 5, 16],
	[66, -108, -14, 28, 4, 9],
	[-8, -168, 6, 40, 4, 12],
	[52, -172, -10, 34, 4, 16],
	[-62, -176, 20, 34, 4, 9],
	[104, -146, -28, 34, 4, 12],
	[-118, -140, 30, 10, 6, 17],
	[-140, -124, 30, 10, 6, 17],
	# East: five storeys and the towers behind them.
	[98, -58, 84, 26, 4, 5],
	[104, -8, 92, 26, 4, 5],
	[98, 42, 84, 24, 4, 5],
	[150, -64, 60, 9, 6, 16],
	[156, -24, 60, 9, 6, 16],
	[152, 22, 100, 36, 4, 9],
	[150, 84, 120, 30, 4, 9],
	# South, over the street.
	[-60, 112, 176, 30, 4, 5],
	[8, 116, 180, 24, 4, 9],
	[64, 108, 190, 22, 4, 5],
	[-20, 166, 176, 9, 6, 14],
	[40, 170, 186, 36, 4, 9],
	# West stands before the setting sun: far, so that it is only an outline.
	[-150, -70, 70, 28, 4, 9],
	[-176, -22, 88, 9, 6, 16],
	[-182, 6, 88, 9, 6, 16],
	[-160, 48, 96, 34, 4, 9],
	[-136, 96, 116, 26, 4, 5],
]
## Cranes of another site: foot, height, degrees of the jib, how long it is.
const CRANES := [
	[-98, -150, 52.0, 205.0, 34.0], [-72, -164, 44.0, 150.0, 32.0], [120, 60, 46.0, 20.0, 32.0]
]
const MAST := Vector2(-40, -250)
const MAST_HIGH := 110.0
## The street in the south: where the lanterns stand.
const STREET := 66.0
const LANTERNS := 9
const LANTERN_STEP := 26.0

var _tool := SurfaceTool.new()


func _init(blocks: Array = BLOCKS, cranes: Array = CRANES, street := STREET) -> void:
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in blocks.size():
		_build(blocks[i], i)
	for crane: Array in cranes:
		_raise(crane)
	_raise_mast()
	for i in LANTERNS:
		_light(Vector3((i - LANTERNS / 2) * LANTERN_STEP + 11.0, 0, street))
	mesh = _tool.commit()
	var look := ShaderMaterial.new()
	look.shader = LOOK
	material_override = look


func _build(block: Array, number: int) -> void:
	var space := Transform3D(
		Basis(Vector3.UP, deg_to_rad(block[2])), Vector3(block[0], 0, block[1])
	)
	var size := Vector3(block[3] * ROOM, block[5] * FLOOR + 1.1, block[4] * ROOM)
	var paint := PAINTS[number % PAINTS.size()]
	paint.a = fposmod(number * 0.379, 1.0)
	_box(space, Vector3(0, size.y * 0.5, 0), size, paint, true)
	var roof := ROOF
	for i in maxi(1, (block[3] as int) / 8):  # doors to the roof, lifts
		var at := Vector3((i + 0.5) * 8.0 * ROOM - size.x * 0.5, size.y + 1.2, 0)
		if absf(at.x) < size.x * 0.5:
			_box(space, at, Vector3(4.6, 2.4, 4.0), paint.darkened(0.3), false)
	_box(space, Vector3(0, size.y + 0.1, 0), Vector3(size.x + 0.5, 0.35, size.z + 0.5), roof, false)


func _box(space: Transform3D, middle: Vector3, size: Vector3, paint: Color, rooms: bool) -> void:
	var half := size * 0.5
	for side in 4:
		var turn := Basis(Vector3.UP, side * PI * 0.5)
		var wide := half.x if side % 2 == 0 else half.z
		var deep := half.z if side % 2 == 0 else half.x
		var spots: Array[Vector3] = [
			Vector3(-wide, -half.y, deep),
			Vector3(-wide, half.y, deep),
			Vector3(wide, half.y, deep),
			Vector3(wide, -half.y, deep),
		]
		var marks: Array[Vector2] = []
		for spot in spots:
			var up := middle.y + spot.y - 0.9
			marks.append(Vector2(spot.x + wide + side * 200.0 * ROOM, up if rooms else BLANK))
		for i in spots.size():
			spots[i] = space * (middle + turn * spots[i])
		_quad(spots, marks, space.basis * turn * Vector3.BACK, paint, Vector2.ZERO)
	var top: Array[Vector3] = []
	for corner: Vector2 in [Vector2(-1, 1), Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1)]:
		top.append(space * (middle + Vector3(corner.x * half.x, half.y, corner.y * half.z)))
	var none := Vector2(0, BLANK)
	_quad(top, [none, none, none, none], Vector3.UP, ROOF, Vector2.ZERO)


func _quad(
	spots: Array[Vector3], marks: Array[Vector2], face: Vector3, paint: Color, shine: Vector2
) -> void:
	for i: int in [0, 1, 2, 0, 2, 3]:
		_tool.set_normal(face)
		_tool.set_color(paint)
		_tool.set_uv(marks[i])
		_tool.set_uv2(shine)
		_tool.add_vertex(spots[i])


## A lamp that is seen from everywhere.
func _shine(at: Vector3, wide: float, paint: Color, power: float) -> void:
	var none := Vector2(0, BLANK)
	for turn: float in [0.0, PI * 0.5]:
		var aside := Basis(Vector3.UP, turn) * Vector3.RIGHT * wide * 0.5
		var up := Vector3.UP * wide * 0.5
		for flip: float in [-1.0, 1.0]:
			var spots: Array[Vector3] = [
				at - aside * flip - up,
				at - aside * flip + up,
				at + aside * flip + up,
				at + aside * flip - up
			]
			_quad(spots, [none, none, none, none], Vector3.UP, paint, Vector2(1.0, power))


func _beam(from: Vector3, to: Vector3, thick: float, paint := STEEL) -> void:
	var way := to - from
	var side := Vector3.UP if absf(way.normalized().y) < 0.9 else Vector3.RIGHT
	var basis := Basis.looking_at(way.normalized(), side)
	_box(
		Transform3D(basis, (from + to) * 0.5),
		Vector3.ZERO,
		Vector3(thick, thick, way.length()),
		paint,
		false
	)


func _raise(crane: Array) -> void:
	var foot := Vector3(crane[0], 0, crane[1])
	var top: Vector3 = foot + Vector3.UP * (crane[2] as float)
	var way := Vector3.RIGHT.rotated(Vector3.UP, deg_to_rad(crane[3]))
	var jib: Vector3 = top + way * (crane[4] as float)
	_beam(foot, top, 1.1)
	_beam(top - way * 10.0, jib, 0.9)
	_beam(top, top + Vector3.UP * 6.0, 0.7)
	for end: Vector3 in [top.lerp(jib, 0.7), top - way * 9.0]:
		_beam(top + Vector3.UP * 6.0, end, 0.22)
	_box(Transform3D.IDENTITY, top - way * 8.0 + Vector3.DOWN, Vector3(2.2, 2.4, 2.2), STEEL, false)
	_shine(top + Vector3.UP * 6.4, 0.9, RED, 3.0)
	_shine(jib + Vector3.UP * 0.8, 0.8, RED, 3.0)


func _raise_mast() -> void:
	var foot := Vector3(MAST.x, 0, MAST.y)
	for i in 5:
		var low := MAST_HIGH * i / 5.0
		_beam(foot + Vector3.UP * low, foot + Vector3.UP * (low + MAST_HIGH / 5.0), 3.4 - i * 0.6)
		_shine(foot + Vector3.UP * (low + MAST_HIGH / 5.0), 1.7, RED, 3.0)


func _light(foot: Vector3) -> void:
	_beam(foot, foot + Vector3.UP * 8.0, 0.16)
	_beam(foot + Vector3.UP * 8.0, foot + Vector3(0, 8.3, -1.6), 0.10)
	_shine(foot + Vector3(0, 8.15, -1.7), 0.5, LANTERN, 3.4)
