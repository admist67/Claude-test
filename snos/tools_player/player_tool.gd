class_name PlayerTool
extends Node3D
## Base of everything held in the hands. The model hangs in front of the camera.

## A new blow begins: whatever falls until the next one is the doing of this one.
signal struck

## Text for the button that uses this tool.
@export var title := ""
## What to do with it, shown when it is taken.
@export var hint := ""
@export var icon: Texture2D
## What leaves it. Drawn once while the map loads, or the first shot would wait for its shaders.
@export var throws: Array[PackedScene] = []

## Modification -> nodes of the model that it takes the place of. What it brings hangs under
## Model/Mods, a node with the name of every modification.
@export var hides: Dictionary[StringName, PackedStringArray] = {}

## As ToolCards and Mods call it.
var id := &""
## The modification it works with now, or nothing.
var mod := &""
var player: Player
var demolition: Worksite
## Held button: the tool decides whether it repeats.
var trigger := false

var _raise := 0.0


func take_out() -> void:
	visible = true
	_raise = 1.0


func put_away() -> void:
	trigger = false
	visible = false


## Works with this modification from now on, or as it was made. Nothing is held at that moment.
func fit(modification: StringName) -> void:
	mod = modification
	var model := get_node_or_null(^"Model")
	if model == null:
		return
	for whose in hides:
		for part in hides[whose]:
			(model.get_node(part) as Node3D).visible = true
	for part: String in hides.get(mod, PackedStringArray()):
		(model.get_node(part) as Node3D).visible = false
	if model.has_node(^"Mods"):
		for part: Node3D in model.get_node(^"Mods").get_children():
			part.visible = part.name == mod


func press() -> void:
	trigger = true


func release() -> void:
	trigger = false


## Takes back everything it left on the map.
func clear() -> void:
	pass


## 1 right after a shot … 0 when ready again; drawn round the button.
func waiting() -> float:
	return 0.0


func _sway(delta: float) -> Transform3D:
	_raise = lerpf(_raise, 0.0, 1.0 - exp(-10.0 * delta))
	var pace := minf(Vector2(player.velocity.x, player.velocity.z).length() / Player.RUN, 1.0)
	var beat := Time.get_ticks_msec() * 0.001
	var bob := Vector3(sin(beat * 6.5) * 0.012, absf(cos(beat * 6.5)) * 0.014, 0) * pace
	bob.y += sin(beat * 1.6) * 0.003 - _raise * 0.55
	return Transform3D(Basis.from_euler(Vector3(-_raise * 0.7, 0, 0)), bob)
