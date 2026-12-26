class_name Flare
extends RigidBody3D
## A smoking beacon. Bounces, comes to rest, and a few seconds later a bomb falls on it, three in
## a row or five tons of iron.

const BURNS := 2.6
const PUFFS := 0.045
const HELD := 7.0
## A row goes on from the beacon the way it was thrown: metres and seconds between two bombs.
const ROW := 3
const APART := 7.5
const LATER := 0.35
const SKY := 40.0

## The modification of the tool that threw it, or nothing.
@export var kind := &""
@export var smoke := Color(1.0, 0.30, 0.02, 0.8)

var _site: Worksite
var _age := 0.0
var _puffed := 0.0
var _called := false
var _way := Vector3.FORWARD


func throw(site: Worksite, from: Vector3, speed: Vector3) -> void:
	_site = site
	_way = (speed * Vector3(1, 0, 1)).normalized()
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
		_site.fx.signal_smoke(global_position + Vector3.UP * 0.08, smoke)
	if _age > BURNS and not _called:
		_called = true
		_call()
	elif _age > BURNS + 6.0:
		queue_free()


func _call() -> void:
	match kind:
		&"row":
			_site.fx.sounds.play("plane", global_position + Vector3.UP * 6.0, 1.5)
			for i in ROW:
				var bomb: Bomb = preload("res://tools_player/beacon/bomb_small.tscn").instantiate()
				if i == 0:
					bomb.drop(_site, self, global_position, -_way)
				else:
					bomb.drop(_site, null, _ground(_way * APART * i), -_way, LATER * i)
		&"iron":
			var iron: Iron = preload("res://tools_player/beacon/iron.tscn").instantiate()
			iron.drop(_site, self)
		_:
			var bomb: Bomb = preload("res://tools_player/beacon/bomb.tscn").instantiate()
			var side := Vector3.FORWARD.rotated(Vector3.UP, randf() * TAU)
			bomb.drop(_site, self, global_position, side)


## The ground so far from here, whatever stands on it.
func _ground(aside: Vector3) -> Vector3:
	var over := global_position + aside + Vector3.UP * SKY
	var down := PhysicsRayQueryParameters3D.create(
		over, over + Vector3.DOWN * SKY * 2.0, Demolition.GROUND_LAYER
	)
	var hit := get_world_3d().direct_space_state.intersect_ray(down)
	return hit.position if hit else global_position + aside
