class_name CraneLift
extends Node3D
## The hook of a crane that comes down for a big find, takes it on four slings and is gone with it.

const HOOK := preload("res://career/finds/hook.glb")
const CABLE := preload("res://tools_player/winch/cable.tscn")
## Metres of rope over the hook, and how far up it starts.
const ROPE := 60.0
const FROM := 24.0
## Metres between the hook and the top of the thing.
const SLINGS := 1.1
## Seconds: down, making fast, and up with this many metres per second squared.
const COMES := 1.0
const TIES := 0.45
const RISES := 3.6
const PULLS := 6.5
const SWAYS := 0.05

var _model: Node3D
var _box := AABB()
var _home := Transform3D.IDENTITY
var _hang := Vector3.ZERO
var _hook: Node3D
var _rope: MeshInstance3D
var _slings: Array[MeshInstance3D] = []
var _time := 0.0
var _fx: Fx
var _tied := false


func _init() -> void:
	physics_interpolation_mode = PHYSICS_INTERPOLATION_MODE_OFF
	_hook = HOOK.instantiate()
	SurfaceLibrary.dress(_hook)
	add_child(_hook)
	_rope = CABLE.instantiate()
	add_child(_rope)
	for i in 4:
		_slings.append(CABLE.instantiate())
		add_child(_slings[i])


func lift(find: Find, fx: Fx) -> void:
	_fx = fx
	_home = find.global_transform
	_model = Pickup.model_of(find, self)
	_box = (_model.get_child(0) as MeshInstance3D).get_aabb()
	add_to_group(Demolition.RUBBLE)
	var top := find.room()
	_hang = Vector3(top.get_center().x, top.end.y + SLINGS, top.get_center().z)
	_model.transform = _home
	Pickup.shine(_model, 0.0)
	fx.sounds.play("crane_run", _hang, 1.3)
	_place(0.0)


func _process(delta: float) -> void:
	_time += delta
	var up := maxf(_time - COMES - TIES, 0.0)
	if not _tied and _time > COMES:
		_tied = true
		_fx.sounds.play("chain_drop", _hang, 1.2)
		_fx.sounds.play("hook_bite", _hang, 0.9, 0.7)
	_place(0.5 * PULLS * up * up)
	Pickup.shine(_model, smoothstep(0.0, COMES, _time) * (1.0 - smoothstep(0.6, 2.0, up)))
	if up > RISES:
		queue_free()


## The hook hangs, the thing on it goes along once the slings are tight.
func _place(raised: float) -> void:
	var down := clampf(_time / COMES, 0.0, 1.0)
	var at := _hang + Vector3.UP * (raised + FROM * pow(1.0 - down, 2.0))
	var swing := SWAYS * sin(_time * 2.1) * smoothstep(0.0, 4.0, raised)
	_hook.transform = Transform3D(Basis(Vector3.BACK, swing * 0.5), at)
	var turn := Basis(Vector3.UP, raised * 0.05) * Basis(Vector3.BACK, swing)
	var level := _home.basis.slerp(_flat(), smoothstep(0.0, 1.5, raised))
	var middle := _home * _box.get_center()
	var held := _hang - middle
	_model.basis = turn * level
	_model.position = at - turn * held - _model.basis * _box.get_center()
	if raised <= 0.0:
		_model.transform = _home
	_string(_rope, at + Vector3.UP * 0.9, at + Vector3.UP * ROPE, 1.7)
	var tight := smoothstep(0.0, TIES, _time - COMES)
	for i in 4:
		var corner := _box.position + _box.size * _corner(i)
		_slings[i].visible = tight > 0.0
		_string(_slings[i], at, at.lerp(_model.transform * corner, tight), 0.8)


## Hanging it finds its level, whichever way it lay.
func _flat() -> Basis:
	return Basis(Vector3.UP, _home.basis.get_euler().y)


static func _corner(which: int) -> Vector3:
	return Vector3(0.12 + 0.76 * (which % 2), 0.55, 0.14 + 0.72 * floorf(which * 0.5))


static func _string(cable: MeshInstance3D, from: Vector3, to: Vector3, thick: float) -> void:
	var way := to - from
	if way.length() < 0.01:
		return
	var side := Vector3.UP if absf(way.normalized().y) < 0.98 else Vector3.RIGHT
	var turn := Basis.looking_at(way.normalized(), side)
	cable.transform = Transform3D(turn, from).scaled_local(Vector3(thick, thick, way.length()))
