class_name DiggerSeat
extends PlayerTool
## The place of the driver: takes the player along, looks at the machine from behind, and passes on
## where to go and where to strike. For the rest of the game it is one more tool.

## The player has got in or out.
signal left

## Metres: how close one has to be to get in, from the middle of the machine.
const NEAR := 4.2
## The eye: above the ground, to the side of the arm, and behind.
const HEAD := 3.7
const ASIDE := -1.15
const BEHIND := 6.4
const CLOSEST := 1.6
const SKIN := 0.35
## How far it looks for something to strike, and how deep the teeth go into it.
const SIGHT := 40.0
const BITES := 0.7
## A touch of the button is still a whole blow, seconds.
const TAP := 0.55
## Places to get out, as shares of the machine's half width and length.
const DOORS: Array[Vector2] = [
	Vector2(-2.1, 0.2),
	Vector2(-2.1, 1.6),
	Vector2(-2.1, -1.4),
	Vector2(2.1, 0.2),
	Vector2(2.1, 1.6),
	Vector2(0, 3.1),
	Vector2(2.1, -1.4),
	Vector2(0, -3.4),
]

var machine: DrivenDigger
## Whether the teeth come as far as where the driver looks.
var in_reach := false

var _tapped := 0.0
var _wants_out := false
## There is something where the driver looks.
var _sees := false
var _far := BEHIND
var _room := BEHIND
var _high := 0.0


func _init(digger: DrivenDigger) -> void:
	machine = digger
	id = &"digger"
	name = "Seat"
	icon = load("res://ui/icons/bucket.svg")
	title = "Экскаватор"
	demolition = digger.site()
	if digger.arm.tied:
		hint = "Держите кнопку: стрела бьёт с разворота"
	else:
		hint = "Держите кнопку: стрела бьёт, куда смотрите"
	digger.add_child(self)
	digger.force().struck.connect(struck.emit)


func is_near(who: Player) -> bool:
	var away := who.global_position - machine.global_position
	return Vector2(away.x, away.z).length() < NEAR and absf(away.y) < 2.5


func board(who: Player) -> void:
	player = who
	who.ride = self
	_wants_out = false
	machine.manned = true
	_far = 2.0
	_room = BEHIND
	_high = machine.global_position.y


func take_out() -> void:
	pass


func put_away() -> void:
	super()
	machine.goal = Vector3.INF


func press() -> void:
	super()
	_tapped = TAP


## Out of the cab: with the next tick, only then one can look for room beside the machine.
func leave() -> void:
	_wants_out = true


## Lets the driver go, who is put somewhere else.
func let_go() -> void:
	if player == null:
		return
	put_away()
	machine.manned = false
	machine.wish = Vector3.ZERO
	player.ride = null
	player = null
	left.emit()


func _way_out(who: Player) -> Vector3:
	var at := machine.global_transform
	var space := machine.get_world_3d().direct_space_state
	var body := CapsuleShape3D.new()
	body.radius = 0.32
	body.height = 1.7
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = body
	query.exclude = [who.get_rid()]
	query.collision_mask = Demolition.GROUND_LAYER | Structure.LAYER | Demolition.BIG_LAYER
	for door in DOORS:
		var over := at * Vector3(door.x, 2.6, door.y)
		var down := PhysicsRayQueryParameters3D.create(
			over, over + Vector3.DOWN * 5.0, query.collision_mask, query.exclude
		)
		var ground := space.intersect_ray(down)
		if ground.is_empty() or absf(ground.position.y - at.origin.y) > 1.2:
			continue
		query.transform = Transform3D(Basis.IDENTITY, ground.position + Vector3.UP * 0.95)
		if space.intersect_shape(query, 1).is_empty():
			return ground.position + Vector3.UP * 0.05
	return at * Vector3(0, DiggerArm.RING + 2.3, 0.6)


## Once per tick while riding: `push` is what the thumb says, as for walking.
func drive(push: Vector2, facing: Basis, delta: float) -> void:
	if _wants_out:
		player.stand_beside(_way_out(player), machine.look)
		return
	var heading := facing.get_euler().y
	machine.wish = Basis(Vector3.UP, heading) * Vector3(push.x, 0, push.y)
	machine.look = heading
	_tapped = maxf(_tapped - delta, 0.0)
	var eye := _eye(facing, _far, machine.global_position)
	_room = _find_room(facing)
	var spot := _find_spot(eye, -facing.z)
	var foot := machine.global_position + Vector3.UP * (DiggerArm.RING + DiggerArm.FOOT.y)
	in_reach = _sees and foot.distance_to(spot) < machine.arm.longest() + DiggerArm.FOOT.z
	machine.goal = spot - facing.z * BITES if trigger or _tapped > 0.0 else Vector3.INF


func _pivot(facing: Basis, at: Vector3) -> Vector3:
	var right := (facing.x * Vector3(1, 0, 1)).normalized()
	return at + Vector3.UP * HEAD + right * ASIDE


func _eye(facing: Basis, far: float, at: Vector3) -> Vector3:
	return _pivot(facing, at) + facing.z * far


## Nothing may come between the eye and the machine.
func _find_room(facing: Basis) -> float:
	var from := _pivot(facing, machine.global_position)
	var hit := _ray(from, from + facing.z * (BEHIND + SKIN))
	return maxf(from.distance_to(hit.position) - SKIN, CLOSEST) if hit else BEHIND


func _find_spot(eye: Vector3, way: Vector3) -> Vector3:
	var from := eye + way * maxf(_far - 1.0, 0.0)
	var hit := _ray(from, from + way * SIGHT)
	_sees = not hit.is_empty()
	if hit:
		return hit.position
	return eye + way * (_far + machine.arm.longest())


func _ray(from: Vector3, to: Vector3) -> Dictionary:
	var query := PhysicsRayQueryParameters3D.create(from, to, DiggerFeet.SOLID, machine.known)
	return machine.get_world_3d().direct_space_state.intersect_ray(query)


## Where the picture is taken from, every frame.
func view(facing: Basis, delta: float) -> Vector3:
	var at := machine.get_global_transform_interpolated().origin
	_high = lerpf(_high, at.y, 1.0 - exp(-6.0 * delta))
	at.y = _high
	var quick := 18.0 if _room < _far else 3.0
	_far = lerpf(_far, _room, 1.0 - exp(-quick * delta))
	return _eye(facing, _far, at)


## The driver himself, for whoever asks where the player is.
func cab() -> Vector3:
	return machine.global_transform * Vector3(0, DiggerArm.RING + 0.2, 0)


## How long the blow goes on is up to the thumb.
func waiting() -> float:
	return 0.0
