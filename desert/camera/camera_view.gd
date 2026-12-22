class_name CameraView
extends Node
## One way to look at the player. The rig asks the active view for a pose each frame; a new view
## (cockpit, hood, first person on foot) is a new child of the rig.

var fov := 65.0


## Called when the view takes over or the target has been moved at once.
func snap(_target: Node3D) -> void:
	pass


## Where the camera stands. `look` is the player's extra turn in radians: x right, y up.
func pose(_target: Node3D, _look: Vector2, _delta: float) -> Transform3D:
	return Transform3D.IDENTITY
