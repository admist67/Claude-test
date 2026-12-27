class_name Pickup
extends Node3D
## A small find on its way to the player: it rises, turns once round, shines and comes flying.

const SHINE := preload("res://career/finds/shine.gdshader")
const RISES := 0.6
const FLIES := 0.42
const HIGH := 0.34
## Where it goes, seen from the eyes, and how small it is when it gets there.
const HANDS := Vector3(0.0, -0.42, -0.55)
const LEFT := 0.10

var _model: Node3D
var _time := 0.0
var _from := Vector3.ZERO
var _middle := Vector3.ZERO


## Takes the model out of the find, which is no longer needed.
func take(find: Find) -> void:
	var home := find.global_transform
	_model = Pickup.model_of(find, self)
	_middle = (_model.get_child(0) as MeshInstance3D).get_aabb().get_center()
	add_to_group(Demolition.RUBBLE)
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	global_transform = Transform3D(home.basis, home * _middle)
	_from = global_position
	_model.position = -_middle
	Pickup.shine(_model, 0.0)


## From the find to this node, which is in the tree already.
static func model_of(find: Find, to: Node3D) -> Node3D:
	var model := find.model()
	find.remove_child(model)
	to.add_child(model)
	return model


static func shine(model: Node3D, glow: float) -> void:
	var mesh := model.get_child(0) as MeshInstance3D
	if mesh.material_overlay == null:
		var look := ShaderMaterial.new()
		look.shader = SHINE
		look.set_shader_parameter(&"high", mesh.get_aabb().size.y)
		mesh.material_overlay = look
	mesh.set_instance_shader_parameter(&"glow", glow)


func _process(delta: float) -> void:
	_time += delta
	var rise := clampf(_time / RISES, 0.0, 1.0)
	var fly := clampf((_time - RISES) / FLIES, 0.0, 1.0)
	fly = fly * fly * (3.0 - 2.0 * fly)
	var top := _from + Vector3.UP * HIGH * ease(rise, 0.4)
	var eyes := get_viewport().get_camera_3d().get_global_transform_interpolated()
	var turn := Basis(Vector3.UP, delta * lerpf(2.0, 11.0, rise))
	basis = (turn * basis).orthonormalized() * lerpf(1.0, LEFT, fly)
	position = top.lerp(eyes * HANDS, fly)
	Pickup.shine(_model, rise)
	if fly >= 1.0:
		queue_free()
