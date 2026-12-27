class_name Notch
extends RefCounted
## From where a tower was struck, all blows together: it goes over to that side, like a tree to the
## notch that was cut into it. A blow counts as much as its joules, and only if something broke.
## Of a building that is no tower it stays empty. A tower that another one falls against goes over
## away from it, so silos in a row go down like dominoes.

## Metres that a way has to have to lead anywhere.
const LEAST := 0.05
## How hard a tower that goes over leans on the next one, as a share of its own weight, and metres:
## less than this only scratches it.
const LEANS := 0.3
const SCRATCH := 0.5

var way := Vector3.ZERO
## What leans on the tower moves its weight so far to the side, in metres.
var shove := Vector2.ZERO


func clear() -> void:
	way = Vector3.ZERO
	shove = Vector2.ZERO


func is_there() -> bool:
	return not way.is_zero_approx()


## A blow that flew along `direction`.
func hit(tower: Structure, direction: Vector3, energy: float) -> void:
	var from := -direction * Vector3(1, 0, 1)
	if tower.blueprint.tower and from.length() > LEAST:
		way += from.normalized() * energy


## An explosion beside it; one inside pushes the walls apart to all sides.
func blast(tower: Structure, point: Vector3, energy: float) -> void:
	if not tower.blueprint.tower:
		return
	var out := (point - tower.middle) * Vector3(1, 0, 1)
	var wide := 0.0
	var parts := 0
	for spot in tower.center:
		if absf(spot.y - point.y) < 1.0:
			wide += ((spot - tower.middle) * Vector3(1, 0, 1)).length()
			parts += 1
	if out.length() * parts > wide:
		hit(tower, -out, energy)


## A part of another tower leans on this one, `at` a height that gives it a lever: if it does so
## harder than any before, this one may go over, too.
static func lean(tower: Structure, falling: Debris, at: Vector3) -> void:
	var from := falling.structure
	falling.propped = falling.propped or from != tower
	if from == tower or not (tower.blueprint.tower and from.blueprint.tower):
		return
	var far := LEANS * falling.mass / tower.total_mass * at.y
	if far <= maxf(tower.notch.shove.length(), SCRATCH):
		return
	var on := ((tower.middle - from.middle) * Vector3(1, 0, 1)).normalized()
	tower.notch.shove = Vector2(on.x, on.z) * far
	tower.notch.way = on * falling.mass
	tower.needs_solve = true
