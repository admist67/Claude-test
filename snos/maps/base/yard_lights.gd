class_name YardLights
extends Node3D
## Lamps and lit windows of the yard. A light goes out as soon as what holds it breaks or moves, and
## burns again once the yard has been put in order. On the ground the shader of the ground shows the
## light of the lamps, see site_ground.gdshaderinc; the few real lights are for all the rest.

const WARM := Color(1.0, 0.70, 0.40)
## Layers of what no lamp shines on, and of what does not break. Every wall with trophies and the
## tea table have a layer of their own from OWN on: every light costs on all it shines on.
const OWN := 8
const UNLIT := 4
const FIRM := 2
const LIT := 1
## So many lamps the ground knows.
const POOLS := 8
const LOOK_EVERY := 0.25
## So far a thing may shake without its lamp going out, metres.
const SHAKEN := 0.12


class Lamp:
	var node: Node3D
	var burns := true
	## Where it hangs, see Demolition.ride(); empty for what never moves.
	var rider := {}
	## The light on the ground: x, y, z and how bright.
	var pool := Vector4.ZERO


## Behind the menu nothing goes out: there all lamps and windows become a part of this.
var still: Still

var _ground: ShaderMaterial
var _site: Demolition
var _lamps: Array[Lamp] = []
var _due := 0.0
var _bulb: StandardMaterial3D
var _pane: StandardMaterial3D


func _init(site: Demolition, ground: ShaderMaterial) -> void:
	_site = site
	_ground = ground
	_bulb = _shining(Color(1.0, 0.78, 0.48) * 3.0)
	_pane = _shining(Color(1.0, 0.60, 0.27) * 1.25)
	_pane.vertex_color_use_as_albedo = true
	set_process(site != null)


static func _shining(color: Color) -> StandardMaterial3D:
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.albedo_color = color
	look.disable_receive_shadows = true
	return look


## A lamp with a tin shade that hangs on its cord, `at` is the bulb. `pool` is how bright the ground
## below is, `mask` the layers it shines on.
func hang(at: Transform3D, light: Vector2, pool: float, mask := LIT | FIRM, rider := {}) -> void:
	var node := Node3D.new()
	node.add_child(BaseShelf.part("hung"))
	node.add_child(_drop(0.045))
	var shining := _light(light, mask)
	shining.position.y = -0.2
	node.add_child(shining)
	_keep(node, at, rider, pool)


## Only the bulb, for lamps that are drawn already and that the ground alone knows of.
func burn(at: Transform3D, size: float, pool: float, rider := {}) -> void:
	_keep(_drop(size), at, rider, pool)


## A light without a lamp, for what stands still.
func shine(at: Transform3D, light: Vector2, pool: float, mask: int) -> void:
	_keep(_light(light, mask), at, {}, pool)


## A window with a lamp on somewhere behind it: light comes from above and gets less downwards.
func light_window(at: Transform3D, size: Vector2, rider := {}) -> void:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in 2:
		for column in 2:
			for corner: Vector2 in [
				Vector2(0, 0),
				Vector2(0, 1),
				Vector2(1, 1),
				Vector2(0, 0),
				Vector2(1, 1),
				Vector2(1, 0)
			]:
				var spot := (Vector2(column, row) + corner) * 0.5
				var lit := 1.0 - 0.62 * Vector2(spot.x - 0.42, (spot.y - 1.0) * 0.8).length() / 0.8
				tool.set_color(Color(lit, lit * lit, lit * lit * lit))
				tool.set_normal(Vector3.BACK)
				tool.add_vertex(Vector3((spot.x - 0.5) * size.x, (spot.y - 0.5) * size.y, 0))
	var pane := MeshInstance3D.new()
	pane.mesh = tool.commit()
	pane.material_override = _pane
	pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_keep(pane, at, rider)


func restore() -> void:
	for lamp in _lamps:
		lamp.node.visible = true
		lamp.burns = true
	light_ground()


## Tells the ground which lamps burn.
func light_ground() -> void:
	var pools := PackedVector4Array()
	for lamp in _lamps:
		if lamp.pool.w > 0.0 and lamp.burns:
			pools.append(lamp.pool)
	pools.resize(POOLS)
	_ground.set_shader_parameter("lamps", pools)


func _drop(size: float) -> MeshInstance3D:
	var ball := SphereMesh.new()
	ball.radius = size
	ball.height = size * 2.0
	ball.radial_segments = 10
	ball.rings = 5
	var node := MeshInstance3D.new()
	node.mesh = ball
	node.material_override = _bulb
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


func _light(light: Vector2, mask: int) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.light_color = WARM
	lamp.light_energy = light.x
	lamp.light_specular = 0.3
	lamp.light_cull_mask = mask
	lamp.omni_range = light.y
	lamp.omni_attenuation = 1.2
	return lamp


func _keep(node: Node3D, at: Transform3D, rider: Dictionary, pool := 0.0) -> void:
	node.transform = at
	add_child(node)
	var lamp := Lamp.new()
	lamp.node = node
	lamp.rider = rider
	lamp.pool = Vector4(at.origin.x, at.origin.y, at.origin.z, pool)
	_lamps.append(lamp)
	if still:
		var holder := Node3D.new()
		for piece: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
			piece.reparent(holder)
		still.add_node(holder, Transform3D.IDENTITY)
		holder.free()


func _process(delta: float) -> void:
	_due -= delta
	if _due > 0.0:
		return
	_due = LOOK_EVERY
	for lamp in _lamps:
		if lamp.rider.is_empty() or not lamp.burns:
			continue
		var way: Variant = _site.ride_transform(lamp.rider)
		var held: Vector3 = lamp.rider.point
		if way == null or ((way as Transform3D) * held).distance_to(held) > SHAKEN:
			lamp.node.visible = false
			lamp.burns = false
			light_ground()
			_site.fx.ricochet(lamp.node.global_position, Vector3.DOWN * 0.5)
