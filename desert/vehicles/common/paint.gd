class_name Paint
extends Resource
## One colour scheme of a vehicle.

@export var title := ""
@export var main := Color.WHITE
@export var stripe := Color.WHITE
@export_range(0.0, 1.0) var dust := 0.45
