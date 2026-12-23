class_name Flare
extends RigidBody3D
## A smoking beacon. Bounces, comes to rest, and a few seconds later a bomb falls on it.

const BURNS := 2.6
const SMOKE := Color(1.0, 0.30, 0.02, 0.8)
const PUFFS := 0.045
const HELD := 7.0

var _site: Worksite
var _age := 0.0
var _puffed := 0.0
var _called := false


func throw(site: Worksite, from: Vector3, speed: Vector3) -> void:
	_site = site
	add_to_group(Demolition.RUBBLE)
	site.add_child(self)
	SurfaceLibrary.dress(self)
	global_position = from
	linear_velocity = speed
	angular_velocity = Vector3(randf_range(-9, 9), randf_range(-4, 4), randf_range(-9, 9))
	reset_physics_interpolation()
	site.fx.sounds.play("hiss", from, 0.7)
	body_entered.connect(_bounced)


func _bounced(_body: Node) -> void:
	if linear_velocity.length() > 1.5:
		_site.fx.sounds.play("metal_hit", global_position, 0.35, 2.0)


func _physics_process(delta: float) -> void:
	_age += delta
	_puffed += delta
	# What it touches holds it, or it would roll off every roof.
	linear_damp = HELD if get_contact_count() > 0 else 0.0
	angular_damp = HELD if get_contact_count() > 0 else 0.5
	if _puffed > PUFFS:
		_puffed = 0.0
		_site.fx.signal_smoke(global_position + Vector3.UP * 0.08, SMOKE)
	if _age > BURNS and not _called:
		_called = true
		var bomb: Bomb = preload("res://tools_player/beacon/bomb.tscn").instantiate()
		bomb.drop(_site, self)
	elif _age > BURNS + 6.0:
		queue_free()
