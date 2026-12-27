class_name Thing
extends RigidBody3D
## A thing of its own among the buildings: a barrel, or something that lay in a house. What tools do
## to it comes through Worksite.dent(), a rope can hold on to it.

## What it is made of: how it sounds and what flies off it.
@export var made_of: DestructMaterial = preload("res://materials/destruct/metal.tres")

## Debris may come to rest on it. Whoever says so also tells when it goes, see Worksite.disturb().
var firm := false


## A blow of so many joules.
func hurt(_energy: float) -> void:
	pass


## Whether debris can lie on this body for good; the ground is a static one.
static func bears(body: Object) -> bool:
	return body is StaticBody3D or (body is Thing and (body as Thing).firm)
