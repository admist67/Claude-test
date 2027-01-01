class_name DiggerPark
extends Node3D
## Brings the excavator along to where one plays and leaves it near the place where one begins. In
## the yard of the brigade a whole one stands there for everybody: on hire, until the own one is
## mended.

## Somebody has got in or out.
signal changed

## Metres from the player's start, and degrees to the side of where he looks: the first free place
## is taken.
const AWAY: Array[float] = [6.5, 8.0, 9.5, 11.5, 14.0]
const ASIDE: Array[float] = [42, -42, 54, -54, 68, -68, 85, -85, 105, -105, 130, -130, 30, -30, 160]
## How it stands there: first as the player does, then askew.
const TURNED: Array[float] = [0, 30, -30, 60, -60, 90]
## The box that has to be free, from its middle: half of its size. In front there is the arm.
const ROOM_AT := Vector3(0, 1.85, -0.9)
const ROOM := Vector3(1.75, 1.45, 3.3)
## The ground below may differ by so much.
const EVEN := 0.22
const EDGE := 2.5
const SOLID := Demolition.GROUND_LAYER | Structure.LAYER | Demolition.BIG_LAYER

var seat: DiggerSeat

var _site: Worksite
var _machine: DrivenDigger


func _init(site: Worksite) -> void:
	_site = site
	name = "DiggerPark"


## The parts that work where one plays now. Without tracks it stays at home.
static func parts(at_base: bool) -> Array[StringName]:
	if at_base:
		return Digger.names()
	var none: Array[StringName] = []
	return Digger.mended() if Digger.drives() else none


## Puts the machine near this start, on a map that stands. Takes a few ticks.
func bring(start: Transform3D, borders: Rect2, at_base: bool) -> void:
	_send_away()
	var along := parts(at_base)
	if along.is_empty():
		return
	await get_tree().physics_frame
	await get_tree().physics_frame
	var place := _in_yard() if at_base else _find(start, borders)
	if place.origin == Vector3.INF:
		return
	_machine = DrivenDigger.new(_site, along, borders)
	add_child(_machine)
	_machine.park(place)
	seat = DiggerSeat.new(_machine)
	seat.left.connect(changed.emit)
	# The first look at it must not cost a frame while playing.
	await get_tree().process_frame


static func _in_yard() -> Transform3D:
	return BaseEarned.digger() if Digger.is_whole() else BaseEarned.hired()


func _send_away() -> void:
	if _machine:
		seat = null
		_machine.queue_free()
		_machine = null


func go_home() -> void:
	if _machine:
		_machine.go_home()


## Whether the player may get in now.
func is_near(who: Player) -> bool:
	return seat != null and who.ride == null and seat.is_near(who)


func board(who: Player) -> void:
	if seat and who.ride == null:
		who.get_in(seat)
		changed.emit()


func _find(start: Transform3D, borders: Rect2) -> Transform3D:
	var yaw := start.basis.get_euler().y
	var inside := borders.grow(-EDGE)
	for turned in TURNED:
		for far in AWAY:
			for aside in ASIDE:
				var way := Basis(Vector3.UP, yaw - deg_to_rad(aside)) * Vector3.FORWARD
				var at := start.origin + way * far
				if not inside.has_point(Vector2(at.x, at.z)):
					continue
				var place := Transform3D(Basis(Vector3.UP, yaw + deg_to_rad(turned)), at)
				if _is_free(place, start.origin + Vector3.UP * 1.5):
					return place
	return Transform3D(Basis.IDENTITY, Vector3.INF)


## Nothing in its box, even ground below, and nothing between the player and the machine.
func _is_free(place: Transform3D, eyes: Vector3) -> bool:
	var space := get_world_3d().direct_space_state
	var query := PhysicsShapeQueryParameters3D.new()
	var box := BoxShape3D.new()
	box.size = ROOM * 2.0
	query.shape = box
	query.collision_mask = SOLID
	query.transform = place * Transform3D(Basis.IDENTITY, ROOM_AT)
	if space.intersect_shape(query, 1):
		return false
	var to := place.origin + Vector3.UP * 1.5
	if space.intersect_ray(PhysicsRayQueryParameters3D.create(eyes, to, SOLID)):
		return false
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var over := place * Vector3(corner.x * 1.2, 1.0, corner.y * 1.8)
		var down := PhysicsRayQueryParameters3D.create(over, over + Vector3.DOWN * 2.0, SOLID)
		var ground := space.intersect_ray(down)
		if ground.is_empty() or absf(ground.position.y - place.origin.y) > EVEN:
			return false
	return true
