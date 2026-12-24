class_name GameMap
extends Node3D
## A place to break. The game asks it to build itself and then only talks to Demolition.

signal progressed(part: float)

## Where the player appears; -Z is where they look.
@export var start := Transform3D.IDENTITY
## The player does not walk out of this rectangle (x and z). No size: no borders.
@export var borders := Rect2()
## Where the speed test stands to look out into the open and then turns to where there is most.
@export var corner := Vector3(-33, 0.05, -95)
@export var outwards := Vector3(-1, 0, -1)
@export var inwards := Vector3(0.45, 0, 0.9)
## Light, sky and colours: a name from StyleVariants.
@export var look := "golden"


## Puts everything breakable on the site. May take several frames.
func build(_site: Demolition) -> void:
	pass


## Called after the site has been put back in order.
func restore() -> void:
	pass


## What the player walks on.
func ground() -> ShaderMaterial:
	return SurfaceLibrary.solid("ground")
