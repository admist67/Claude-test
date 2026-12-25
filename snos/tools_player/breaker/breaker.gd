extends PowerTool
## Breaker: short hard blows one after another crumble brick and concrete where it is pointed.

const ENERGY := 330.0
const RADIUS := 0.30
const PUSH := 1.3
## How well the chisel takes a material.
const BITE := {
	&"wood_hit": 0.3,
	&"glass_break": 1.0,
	&"slate_hit": 1.0,
	&"brick_hit": 1.0,
	&"concrete_hit": 2.0,
	&"metal_hit": 0.7,
}

var _blow := 0.0
var _count := 0

@onready var _engine: Motor = $Engine
@onready var _chisel: Node3D = $Model/chisel


func _ready() -> void:
	super()
	_sink(["chisel"])


func _bite(hit: Dictionary, _spent: float) -> void:
	_blow = 1.0
	_count += 1
	var material := demolition.material_at(hit)
	var power: float = Tuning.value("machines")
	if material:
		var energy: float = ENERGY * power * BITE.get(material.hit_sound, 0.5)
		demolition.strike(hit, hit.way, energy, RADIUS, PUSH, true)
	elif demolition.dent(hit, ENERGY * power, true):
		material = Keg.STEEL
	else:  # the ground
		material = load("res://materials/destruct/brick.tres")
	demolition.fx.grind(material, hit.position, hit.normal * 2.4, 4)
	if _count % 3 == 0:
		demolition.fx.sounds.play(material.hit_sound, hit.position, 0.5, 1.15)
	player.kick(0.26)


func _pose() -> Transform3D:
	var pose := super()
	pose.origin += _tremble(0.0007 * speed + 0.0022 * load)
	pose.origin.z += 0.012 * _blow
	return pose


func _run(delta: float) -> void:
	_blow = move_toward(_blow, 0.0, delta * 16.0)
	_chisel.position.z = -0.022 * _blow
	var loud := lerpf(0.26, 0.62, load) * speed if visible else 0.0
	_engine.run(loud, lerpf(1.12, 0.96, load), delta)
