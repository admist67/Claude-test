class_name Lane
extends Node3D
## A strip marked out on the ground: stripes, and stakes with flags along its sides. Things fall
## into it or are brought there.

const STAKE := preload("res://career/stake.glb")
## Metres between two stakes, at most, and between two bars of the chalk.
const STAKES := 3.4
const BARS := 2.3
const LINE := 0.17
const BAR := 0.34
const LIFT := 0.03
## Something as near as this to a stake knocks it over.
const NEAR := 0.35
const LOOKS := 0.15

var strip: Strip

var _stakes: Array[MeshInstance3D] = []
var _homes: Array[Transform3D] = []
var _down: Array[bool] = []
var _since := 0.0
var _probe := SphereShape3D.new()


## Where the strip lies. `line` has [x, z] of the middle of its near end, `turn` in degrees (0 goes
## to -Z, 90 to -X), `long` and `wide` in metres.
class Strip:
	extends RefCounted
	var place := Transform3D.IDENTITY
	var long := 1.0
	var wide := 1.0
	var _back := Transform3D.IDENTITY

	func _init(line: Dictionary) -> void:
		long = line.long
		wide = line.wide
		var turn := Basis(Vector3.UP, deg_to_rad(line.turn))
		place = Transform3D(turn, Vector3(line.at[0], 0, line.at[1]))
		_back = place.affine_inverse()

	func middle() -> Vector3:
		return place * Vector3(0, 0, -long * 0.5)

	func has(point: Vector3) -> bool:
		return away(point) <= 0.0

	## Metres to its edge, 0 inside.
	func away(point: Vector3) -> float:
		var at := _back * point
		return (
			Vector2(
				maxf(absf(at.x) - wide * 0.5, 0.0), maxf(absf(at.z + long * 0.5) - long * 0.5, 0.0)
			)
			. length()
		)

	## How much of a piece lies in it, by weight.
	func share_of(debris: Debris) -> float:
		var structure := debris.structure
		var frame := _back * debris.now * Transform3D(Basis.IDENTITY, -debris.origin)
		var inside := 0.0
		var all := 0.0
		for shard in debris.shards:
			var at := frame * structure.center[shard]
			var weight := structure.graph.mass[shard]
			all += weight
			if absf(at.x) <= wide * 0.5 and at.z <= 0.0 and at.z >= -long:
				inside += weight
		return inside / maxf(all, 0.001)


func _init(line: Dictionary) -> void:
	strip = Strip.new(line)
	transform = strip.place
	_probe.radius = NEAR


func _ready() -> void:
	add_child(_chalk())
	var cloth := ShaderMaterial.new()
	cloth.shader = preload("res://career/stake.gdshader")
	var root := STAKE.instantiate()
	var mesh := (root.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	root.free()
	var gaps := maxi(ceili(strip.long / STAKES), 1)
	for side: float in [-1.0, 1.0]:
		for i in gaps + 1:
			var stake := MeshInstance3D.new()
			stake.mesh = mesh
			stake.material_override = cloth
			# Pushed in by hand: none stands quite upright, the wind takes all flags the same way.
			var lean := Vector3(sin(i * 2.4 + side) * 0.05, 0.0, cos(i * 3.1 + side) * 0.05)
			var at := Vector3(side * strip.wide * 0.5, 0, -strip.long * i / gaps)
			var flies := Basis(Vector3.UP, 0.35 + sin(i * 1.9 + side) * 0.16)
			stake.transform = Transform3D(
				strip.place.basis.inverse() * flies * Basis.from_euler(lean), at
			)
			add_child(stake)
			_stakes.append(stake)
			_homes.append(stake.transform)
			_down.append(false)


func stand_up() -> void:
	for i in _stakes.size():
		_stakes[i].transform = _homes[i]
		_down[i] = false


## Two lines with bars between them, as long as the strip.
func _chalk() -> MeshInstance3D:
	var paint := SurfaceTool.new()
	paint.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half := strip.wide * 0.5
	for side: float in [-1.0, 1.0]:
		var x := side * (half - LINE * 0.5)
		_stripe(paint, Vector2(x, 0), Vector2(x, -strip.long), LINE)
	var count := maxi(roundi(strip.long / BARS), 1)
	for i in count + 1:
		var z := -clampf(strip.long * i / count, BAR * 0.5, strip.long - BAR * 0.5)
		_stripe(paint, Vector2(-half + LINE, z), Vector2(half - LINE, z), BAR)
	var chalk := ShaderMaterial.new()
	chalk.shader = preload("res://career/lane.gdshader")
	paint.set_material(chalk)
	var made := MeshInstance3D.new()
	made.mesh = paint.commit()
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	made.position.y = LIFT
	return made


func _stripe(paint: SurfaceTool, from: Vector2, to: Vector2, wide: float) -> void:
	var side := (to - from).orthogonal().normalized() * wide * 0.5
	var corners := [[from - side, 0.0], [from + side, 1.0], [to + side, 1.0], [to - side, 0.0]]
	for i: int in [0, 1, 2, 0, 2, 3]:
		var at: Vector2 = corners[i][0]
		paint.set_normal(Vector3.UP)
		paint.set_uv(Vector2(corners[i][1], 0.0))
		paint.add_vertex(Vector3(at.x, 0, at.y))


## What falls on a stake lays it down.
func _physics_process(delta: float) -> void:
	_since += delta
	if _since < LOOKS:
		return
	_since = 0.0
	var space := get_world_3d().direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = _probe
	query.collision_mask = Demolition.BIG_LAYER
	for i in _stakes.size():
		if _down[i]:
			continue
		var at := _stakes[i].global_position
		query.transform.origin = at + Vector3.UP * 0.7
		if space.intersect_shape(query, 1).is_empty():
			continue
		_down[i] = true
		var over := Basis(Vector3(cos(at.x * 3.0), 0, sin(at.z * 3.0)).normalized(), 1.5)
		var lies := Transform3D(over * _homes[i].basis, _homes[i].origin + Vector3.UP * 0.05)
		create_tween().tween_property(_stakes[i], "transform", lies, 0.25).set_ease(Tween.EASE_IN)
