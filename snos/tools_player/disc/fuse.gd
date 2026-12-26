class_name Fuse
extends Node3D
## The charge of a blasting disc: once it burns it beeps faster and faster, then it goes off and
## takes along what carries it.

const ENERGY := 17000.0
const RADIUS := 1.75
const PUSH := 7.5
## Seconds after which it beeps, the last one is the bang.
const BEATS: Array[float] = [0.0, 0.3, 0.55, 0.74, 0.88, 1.0]
const BLINK := 0.1

var _site: Worksite
var _age := 0.0
var _beat := 0

@onready var _light: MeshInstance3D = $Light


func _ready() -> void:
	set_physics_process(false)


func burn(site: Worksite) -> void:
	_site = site
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	_age += delta
	_light.visible = _beat == 0 or _age - BEATS[_beat - 1] < BLINK
	if _age < BEATS[_beat]:
		return
	_beat += 1
	if _beat < BEATS.size():
		_site.fx.sounds.play("beep", global_position, 1.0, 1.0 + 0.09 * _beat)
		return
	set_physics_process(false)
	var power := Tuning.value("blast")
	var radius := RADIUS * Tuning.value("blast_radius")
	# From the middle of the plate, a little to its open side: not from inside a wall.
	_site.explode(global_position, ENERGY * power, radius, PUSH * sqrt(power))
	get_parent().queue_free()
