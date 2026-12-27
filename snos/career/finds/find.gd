class_name Find
extends Thing
## One of the hidden things in its house. It sleeps until something happens to that house. A knock
## and a fall of one floor do no harm; a straight blow, a blast close by, a heavy piece on top or a
## long fall leave nothing but pieces of it, until the site is put up again.

signal broken

## `mass` in kilograms, `stands` in joules of blows, all together.
const MAKES := {
	&"samovar": {"mass": 9.0, "stands": 900.0, "smash": "smash_metal"},
	&"radio": {"mass": 24.0, "stands": 700.0, "of": "wood", "smash": "wood_crack"},
	&"motorbike": {"mass": 320.0, "stands": 2600.0, "smash": "smash_metal"},
	&"cat": {"mass": 7.0, "stands": 500.0, "of": "brick", "smash": "smash_clay"},
	&"trolley": {"mass": 480.0, "stands": 3000.0, "smash": "smash_metal"},
	&"typewriter": {"mass": 14.0, "stands": 1200.0, "smash": "smash_metal"},
	&"guitar": {"mass": 3.0, "stands": 450.0, "of": "wood", "smash": "smash_strings"},
	&"capsule": {"mass": 60.0, "stands": 3000.0, "smash": "smash_metal"},
	&"boat": {"mass": 190.0, "stands": 1600.0, "of": "wood", "smash": "wood_crack"},
}
## What falls on it is softer than a hammer: it stands so many times the joules.
const SOFTER := 2.0
## Metres per second that it may lose at once: from a fall of four metres.
const LANDS := 9.0
## A blast breaks it up to this share of its radius, up to the second one it only throws it about.
const CLOSE := 0.75
const FELT := 1.8
const TOSS := 2.4
const KNOCK := 1.4
## Slower than this it lies still enough for others to lie on it.
const STILL := 0.15
const DEEP := -8.0
const SCATTER := 1.6

static var _hulls: Dictionary[StringName, Shape3D] = {}

var line := {}
## Has gone to pieces, or somebody has it.
var over := false

var _site: Worksite
var _house: Structure
var _lost := 0.0
var _make := {}
var _model: Node3D
var _box := AABB()
var _blows := 0.0
var _was := Vector3.ZERO
var _heard := 0.0
var _breaks := false
var _push := Vector3.ZERO
var _pieces: Array[RigidBody3D] = []


func _init(what: Dictionary) -> void:
	line = what
	name = String(what.id).capitalize()
	_make = MAKES[what.id]
	mass = _make.mass
	if _make.has("of"):
		made_of = load("res://materials/destruct/%s.tres" % _make.of)
	collision_layer = Demolition.BIG_LAYER
	collision_mask = Structure.LAYER | Demolition.GROUND_LAYER | Demolition.BIG_LAYER
	collision_mask |= Demolition.PLAYER_LAYER
	continuous_cd = true
	max_contacts_reported = 8
	angular_damp = 0.6
	physics_material_override = PhysicsMaterial.new()
	physics_material_override.friction = 0.8


## Puts it where it has always been.
func lie(site: Worksite, house: Structure) -> void:
	_site = site
	_house = house
	_lost = house.lost_mass
	_model = Finds.model(line.id)
	add_child(_model)
	_box = (_model.get_child(0) as MeshInstance3D).get_aabb()
	add_child(_hull(line.id, _model.get_child(0)))
	add_to_group(Demolition.RUBBLE)
	var turn := Basis(Vector3.UP, deg_to_rad(line.turn))
	turn = turn * Basis(Vector3.RIGHT, -deg_to_rad(line.get("lean", 0.0)))
	transform = house.place * Transform3D(turn, line.at)
	sleeping = true
	firm = true
	site.add_child(self)
	reset_physics_interpolation()
	site.blasted.connect(_on_blast)


func is_big() -> bool:
	return line.get("big", false)


func middle() -> Vector3:
	return global_transform * _box.get_center()


## Where it is on the map, whichever way it lies.
func room() -> AABB:
	return global_transform * _box


## Metres from a point to its nearest side.
func distance_to(point: Vector3) -> float:
	var at := global_transform.affine_inverse() * point
	return at.distance_to(at.clamp(_box.position, _box.end))


func model() -> Node3D:
	return _model


## From here on nothing can happen to it and it is in nobody's way.
func leave() -> void:
	over = true
	freeze = true
	_go()


func hurt(energy: float) -> void:
	_blows += energy
	if _blows > _make.stands:
		_give_way(Vector3.UP * SCATTER)


func _on_blast(point: Vector3, radius: float) -> void:
	if over:
		return
	var near := distance_to(point)
	var away := (middle() - point).normalized()
	if near < radius * CLOSE:
		_give_way((away + Vector3.UP * 0.4) * SCATTER * 3.0)
	elif near < radius * FELT:
		_wake()
		apply_central_impulse(
			(away + Vector3.UP * 0.5) * mass * TOSS * (1.0 - near / radius / FELT)
		)


## What it lies on may go at any moment now, and nobody tells a sleeping body.
func _wake() -> void:
	can_sleep = false
	sleeping = false


func _give_way(push: Vector3) -> void:
	if not over:
		_breaks = true
		_push = push


func _integrate_forces(state: PhysicsDirectBodyState3D) -> void:
	var jolt := (state.linear_velocity - _was).length()
	_was = state.linear_velocity
	if jolt > LANDS or _pressed(state) > _make.stands * SOFTER:
		_give_way(state.linear_velocity * 0.5 + Vector3.UP * SCATTER)
	elif jolt > KNOCK and _heard <= 0.0:
		_heard = 0.2
		_site.fx.sounds.play(made_of.hit_sound, middle(), minf(jolt * 0.2, 1.0), 1.1)


## Joules of what comes down on it or lies on it, reckoned back from the push that is felt.
func _pressed(state: PhysicsDirectBodyState3D) -> float:
	var push := 0.0
	var heaviest := 0.0
	for i in state.get_contact_count():
		var other := state.get_contact_collider(i)
		if state.get_contact_local_normal(i).y > 0.3:  # it stands on that
			continue
		var piece: Debris = _site._debris_of.get(other)
		var thing := state.get_contact_collider_object(i) as RigidBody3D
		if thing == null and (piece == null or piece.frozen):  # a wall, or the player
			continue
		push += state.get_contact_impulse(i).length()
		heaviest = maxf(heaviest, thing.mass if thing else piece.mass)
	if heaviest == 0.0:
		return 0.0
	var speed := push * (mass + heaviest) / (mass * heaviest)
	return 0.5 * heaviest * speed * speed


func _physics_process(delta: float) -> void:
	_heard -= delta
	if _house.lost_mass != _lost:
		_lost = _house.lost_mass
		if not over:
			_wake()
		for piece in _pieces:
			piece.sleeping = false
	if over:
		return
	if _breaks or global_position.y < DEEP:
		_shatter()
		return
	var still := sleeping or linear_velocity.length_squared() < STILL * STILL
	if firm and not still:
		_site.disturb(room())
	firm = still


func _go() -> void:
	_site.blasted.disconnect(_on_blast)
	_site.disturb(room())
	firm = false
	collision_layer = 0
	collision_mask = 0


func _shatter() -> void:
	over = true
	freeze = true
	_go()
	_model.visible = false
	var parts := Finds.pieces(line.id)
	for part: MeshInstance3D in parts.get_children():
		_pieces.append(_loose(part))
	parts.free()
	var at := middle()
	var size := _box.size.length()
	_site.fx.sounds.play(_make.smash, at, 1.5)
	_site.fx.dust(made_of, at, Vector3.UP * 0.8, 0.5 + size * 0.4, 8)
	_site.fx.crumble(made_of, at, Vector3.UP * 1.5, 0.004 * size)
	broken.emit()


## A piece that lies about from now on.
func _loose(part: MeshInstance3D) -> RigidBody3D:
	var piece := RigidBody3D.new()
	var box := part.get_aabb()
	piece.mass = maxf(mass * box.get_volume() / maxf(_box.get_volume(), 0.001) * 0.5, 0.3)
	piece.collision_layer = Demolition.SMALL_LAYER
	piece.collision_mask = Structure.LAYER | Demolition.GROUND_LAYER | Demolition.BIG_LAYER
	piece.physics_material_override = physics_material_override
	piece.angular_damp = 0.8
	piece.add_child(_hull(part.name, part, true))
	part.get_parent().remove_child(part)
	part.owner = null
	piece.add_child(part)
	piece.linear_velocity = _push + (basis * box.get_center()).normalized() * SCATTER
	piece.angular_velocity = Vector3(randfn(0, 2), randfn(0, 2), randfn(0, 2))
	add_child(piece)
	piece.reset_physics_interpolation()
	return piece


## Rounds off what is hollow. Reckoned once, a mesh has thousands of points. The hull of a piece
## is wanted in the middle of the game: the quick kind has more corners.
static func _hull(key: StringName, part: MeshInstance3D, quick := false) -> CollisionShape3D:
	if not _hulls.has(key):
		_hulls[key] = part.mesh.create_convex_shape(true, not quick)
	var shape := CollisionShape3D.new()
	shape.shape = _hulls[key]
	shape.transform = part.transform
	return shape
