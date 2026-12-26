class_name RollingKeg
extends Keg
## A barrel on tyres that is pushed off with its fuse alight: rolls on over hill and dale and right
## through a fence, blows up where it hits something hard, or a moment after it has stopped.

const SPEED := 6.8
## Metres from its axle to the tread, and metres a second that a hard blow takes from it at once.
const AXLE := 0.235
const CRASHES := 3.0
## Not at once: it falls out of the hands first.
const AWAKE := 0.25
## Slower than this for a moment it stands; then it has this long.
const STANDS_STILL := 1.1
const MOMENT := 0.35
const LAST := 1.5
const LONGEST := 14.0
const SOUND := 0.36
## Rolling at least so fast it knocks boards out of its way: joules and kilograms of what gives way,
## joules it has for all of them, and the share of its speed that every row of them takes.
const RAMS := 3.0
const YIELDS := 900.0
const LIGHT := 12.0
const RAM := 9000.0
const SLOWS := 0.82
## Metres that it looks ahead of its middle, and how high above the ground: that is no fence.
const AHEAD := 0.55
const CLEAR := 0.05
const MEETS := 16

var _rolls := 0.0
var _still := 0.0
var _said := 0.0
var _ram := RAM


## `place` has the axle as its upright axis.
func roll(site: Worksite, place: Transform3D, way: Vector3) -> void:
	stand(site, place)
	light(LONGEST)
	linear_velocity = way * SPEED
	angular_velocity = Vector3.UP.cross(way) * SPEED / AXLE
	_was = linear_velocity


func _physics_process(delta: float) -> void:
	_rolls += delta
	var pace := linear_velocity.length()
	if _rolls > AWAKE and (_was - linear_velocity).length() > CRASHES:
		light(0.0)
	_still = _still + delta if pace < STANDS_STILL else 0.0
	if _still > MOMENT:
		light(LAST)
	if pace > RAMS and _ram > 0.0:
		_knock_through(delta)
	_said -= delta
	if _said <= 0.0:
		_said = SOUND
		_site.fx.sounds.play("fizz", global_position, 0.55)
		if get_contact_count() > 0:
			var loud := clampf(pace / SPEED, 0.0, 1.4)
			_site.fx.sounds.play("barrel_roll", global_position, loud, 0.75 + 0.3 * loud)
	super(delta)


## What is as light as a fence and stands right ahead comes off its nails before the barrel is there.
func _knock_through(delta: float) -> void:
	var way := (linear_velocity * Vector3(1, 0, 1)).normalized()
	var ahead := AHEAD + linear_velocity.length() * delta
	var front := BoxShape3D.new()
	front.size = Vector3(LID + 0.06, AXLE * 2.0, ahead)
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = front
	query.collision_mask = Structure.LAYER
	var middle := global_transform * Vector3(0, LID * 0.5, 0) + Vector3.UP * CLEAR
	query.transform = Transform3D(Basis.looking_at(way), middle + way * ahead * 0.5)
	var met := false
	for part in get_world_3d().direct_space_state.intersect_shape(query, MEETS):
		part.position = middle + way * AXLE
		part.normal = -way
		var spot := _site.ride(part)
		var structure: Structure = spot.structure
		var need := structure.grip_of(spot.shard) * Tuning.value("strength")
		if need > YIELDS or need > _ram or structure.graph.mass[spot.shard] > LIGHT:
			continue
		_site.pierce(part, linear_velocity, mass, need * 1.3 + 30.0)
		_ram -= need
		met = true
	if met:
		linear_velocity *= SLOWS
		_was = linear_velocity


func _show_fire(at: Vector3) -> void:
	_site.fx.fuse(at, -linear_velocity * 0.2)
