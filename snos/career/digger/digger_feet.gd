class_name DiggerFeet
extends RefCounted
## What the tracks stand on: feels the ground and the rubble under both of them and lays the machine
## on top, as a stiff thing lies on lumps.

const SOLID := Demolition.GROUND_LAYER | Structure.LAYER | Demolition.BIG_LAYER
## Under each track it feels at these places, metres forwards.
const ALONG: Array[float] = [1.72, 0.9, 0.0, -0.9, -1.72]
## It climbs what is no higher than this and looks for the ground so far below.
const CLIMBS := 0.52
const DEEP := 3.0
## How much less a place counts that the track hangs over.
const HANGS := 0.05
const ROUNDS := 4
const STEEPEST := 0.55
const SETTLES := 9.0

## What it stands on right now: answers of rays, for whoever wants to know what gets crushed.
var touched: Array[Dictionary] = []

var _falls := 0.0


## Where the machine is after this tick, if it is to be at `place` with this heading. `known` are
## the bodies of the machine itself.
func settle(
	space: PhysicsDirectSpaceState3D,
	was: Transform3D,
	place: Transform3D,
	known: Array[RID],
	delta: float
) -> Transform3D:
	var heading := Basis(Vector3.UP, place.basis.get_euler().y)
	var spots := PackedVector3Array()
	touched.clear()
	for side: float in [-1.0, 1.0]:
		for ahead in ALONG:
			var flat := Vector3(side * DiggerModel.GAUGE, 0, -ahead)
			var at := place.origin + heading * flat
			var top := (was * flat).y if was.basis.y.y > 0.1 else was.origin.y
			var query := PhysicsRayQueryParameters3D.create(
				Vector3(at.x, top + CLIMBS, at.z), Vector3(at.x, top - DEEP, at.z), SOLID, known
			)
			var hit := space.intersect_ray(query)
			if hit.is_empty():
				continue
			touched.append(hit)
			spots.append(Vector3(flat.x, hit.position.y, flat.z))
	if spots.is_empty():
		return Transform3D(was.basis, place.origin)
	var plane := _lie_on(spots)
	var high := plane.x
	var origin := Vector3(place.origin.x, was.origin.y, place.origin.z)
	if high < origin.y - 0.02:
		_falls += 9.8 * delta
		origin.y = maxf(high, origin.y - maxf(_falls, 0.9) * delta)
	else:
		_falls = 0.0
		origin.y = lerpf(origin.y, high, 1.0 - exp(-SETTLES * delta))
	var right := (heading * Vector3(1, plane.y, 0)).normalized()
	var back := (heading * Vector3(0, plane.z, 1)).normalized()
	var up := back.cross(right).normalized()
	var wanted := Basis(up.cross(back).normalized(), up, back).orthonormalized()
	# The heading is taken at once, the tilt comes after it.
	var old := Basis(heading * Basis(Vector3.UP, was.basis.get_euler().y).inverse() * was.basis)
	var turn := old.get_rotation_quaternion().slerp(
		wanted.get_rotation_quaternion(), 1.0 - exp(-SETTLES * 0.7 * delta)
	)
	return Transform3D(Basis(turn), origin)


## A plane that lies on the highest of the spots: its height in the middle and its slopes to the
## right and to the back.
func _lie_on(spots: PackedVector3Array) -> Vector3:
	var plane := Vector3(-INF, 0, 0)
	for spot in spots:
		plane.x = maxf(plane.x, spot.y)
	for round in ROUNDS:
		var rows := [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
		var sum := Vector3.ZERO
		for spot in spots:
			var row := Vector3(1, spot.x, spot.z)
			var weight := 1.0 if spot.y > plane.dot(row) - 0.015 or round == 0 else HANGS
			for i in 3:
				rows[i] += row * row[i] * weight
			sum += row * spot.y * weight
		rows[1].y += 0.02  # with little to stand on it stays level
		rows[2].z += 0.02
		var solved := Basis(rows[0], rows[1], rows[2])
		if absf(solved.determinant()) < 1e-6:
			break
		plane = solved.inverse() * sum
	plane.y = clampf(plane.y, -STEEPEST, STEEPEST)
	plane.z = clampf(plane.z, -STEEPEST, STEEPEST)
	return plane
