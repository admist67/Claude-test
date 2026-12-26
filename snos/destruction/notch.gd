class_name Notch
extends RefCounted
## From where a tower was struck, all blows together: it goes over to that side, like a tree to the
## notch that was cut into it. A blow counts as much as its joules, and only if something broke.
## Of a building that is no tower it stays empty.

## Metres that a way has to have to lead anywhere.
const LEAST := 0.05

var way := Vector3.ZERO


func clear() -> void:
	way = Vector3.ZERO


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
