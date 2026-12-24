class_name MapCard
extends Resource
## What the menu and the loading screen know of a map before it is loaded.

@export var id := &""
@export var title := ""
## One short line: what kind of place it is.
@export var place := ""
@export_multiline var about := ""
## Up to three short facts, "27 м — труба".
@export var facts: PackedStringArray = []
## Shown while the map is put together.
@export var loading := "Собираем карту…"
@export_file("*.tscn") var scene := ""
@export var picture: Texture2D
