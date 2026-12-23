class_name GameMap
extends Node3D
## A place to break. The game asks it to build itself and then only talks to Demolition.

signal progressed(part: float)

## Where the player appears; -Z is where they look.
@export var start := Transform3D.IDENTITY
## The player does not walk out of this rectangle (x and z). No size: no borders.
@export var borders := Rect2()


## Puts everything breakable on the site. May take several frames.
func build(_site: Demolition) -> void:
	pass


## Called after the site has been put back in order.
func restore() -> void:
	pass
