extends Node3D
## A person who stands around: plays one looping clip of its model (Quaternius: "Armature|Clip").

@export var clip := "HumanArmature|Man_Idle"
@export var start_offset := 0.6


func _ready() -> void:
	for mi: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		mi.extra_cull_margin = 2.0  # skinned: the bind-pose box is smaller than the moving body
	var players := find_children("*", "AnimationPlayer", true, false)
	if players.is_empty():
		return
	var ap := players[0] as AnimationPlayer
	ap.play(clip)
	ap.seek(start_offset, true)
