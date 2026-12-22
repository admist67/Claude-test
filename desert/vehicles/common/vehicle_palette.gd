class_name VehiclePalette
extends Resource
## Materials of one vehicle model. A model is a single surface; UV.x picks a column here.

@export var names := PackedStringArray()
@export var colors := PackedColorArray()
@export var roughness := PackedFloat32Array()
@export var metallic := PackedFloat32Array()
