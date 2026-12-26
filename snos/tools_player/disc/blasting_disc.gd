class_name BlastingDisc
extends FlyingDisc
## A blade with a charge in its middle. It cuts a little less than a plain one; where it comes to
## rest, in a wall or in the grass, the fuse starts to beep.

const SHARE := 0.7
## With such a weight in its middle it jumps badly: this is left of the pace after a jump.
const HEAVY := 0.5

@onready var _fuse: Fuse = $Fuse


func _ready() -> void:
	super()
	_edge = EDGE * SHARE


func _jump(hit: Dictionary, material: DestructMaterial, keep: float) -> bool:
	return super(hit, material, keep * HEAVY)


func _stick(hit: Dictionary, blow: float) -> bool:
	super(hit, blow)
	_fuse.burn(demolition)
	return false


func _drop() -> RigidBody3D:
	var body := super()
	_fuse.reparent(body, false)
	_fuse.burn(demolition)
	return body
