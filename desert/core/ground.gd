class_name Ground
extends RefCounted
## What a vehicle asks of any location: height and normal under a point, and which surface it is.
## `sample` writes its answer into `y` and `up` to stay free of allocations.

var y := 0.0
var up := Vector3.UP
var loose: Surface = preload("res://surfaces/sand.tres")
var hard: Surface = preload("res://surfaces/clay.tres")
var rock: Surface = preload("res://surfaces/rock.tres")
## Blue is the sunlight baked on the ground, for shaders. May be missing.
var shade_map: Texture2D


func sample(_x: float, _z: float) -> void:
	pass


## 0 loose … 1 hard.
func hardness(_x: float, _z: float) -> float:
	return 1.0


## 0 in the shade … 1 in the sun.
func sunlight(_x: float, _z: float) -> float:
	return 1.0


## Colour of the dust and prints there.
func color(_x: float, _z: float) -> Color:
	return Color.SANDY_BROWN


func height(x: float, z: float) -> float:
	sample(x, z)
	return y
