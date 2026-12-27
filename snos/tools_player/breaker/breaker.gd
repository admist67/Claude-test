extends PowerTool
## Breaker: short hard blows one after another crumble brick and concrete where it is pointed. With a
## hydraulic wedge it cracks a post or a beam from the inside, with a plate it shakes things loose.

const SOIL := preload("res://materials/destruct/brick.tres")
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
## Seconds the wedge needs until a material cracks. Steel only bends.
const WEDGES := {
	&"wood_hit": 1.3,
	&"glass_break": 0.15,
	&"slate_hit": 0.4,
	&"brick_hit": 1.4,
	&"concrete_hit": 1.8,
}
## On a wall it has to stay within so many metres of where it was set.
const SLIPS := 0.35
## Where the feathers, the tongue and the hand of the gauge go when the pressure rises.
const SPREAD := 0.010
const DRIVEN := 0.035
const DIAL_FACES := Vector3(0.0, 0.6157, 0.7880)
const DIAL_FROM := deg_to_rad(135.0)
const DIAL_TURNS := deg_to_rad(270.0)
## How far the plate swings, and what it does to the wall at most, metres.
const SWINGS := 0.007
const TREMBLES := 0.007

const ENGINES := {
	&"": preload("res://audio/breaker_run_0.wav"),
	&"wedge": preload("res://audio/pump_run_0.wav"),
	&"vibro": preload("res://audio/vibro_run_0.wav"),
}
## Metres in front of the eyes where the point of each is.
const POINTS := {&"": 1.05, &"wedge": 1.12, &"vibro": 0.98}

var _blow := 0.0
var _count := 0
## 0 … 1: how hard the wedge pushes already, where it was set and what will come out.
var _pressure := 0.0
var _set_at := {}
var _cracking := PackedInt32Array()
var _next_crack := 0.0
var _shown := 0.0
var _swing := 0.0

@onready var _engine: Motor = $Engine
@onready var _chisel: Node3D = $Model/chisel
@onready var _left: Node3D = $Model/Mods/wedge/wedge_left
@onready var _right: Node3D = $Model/Mods/wedge/wedge_right
@onready var _core: Node3D = $Model/Mods/wedge/wedge_core
@onready var _needle: Node3D = $Model/Mods/wedge/wedge_needle
@onready var _plate: Node3D = $Model/Mods/vibro/vibro_plate
@onready var _plate_at := _plate.position.z


func _ready() -> void:
	super()
	_sink(["chisel"])
	_sink(["Mods/wedge/wedge_left", "Mods/wedge/wedge_right", "Mods/wedge/wedge_core"])


func fit(modification: StringName) -> void:
	super(modification)
	point = POINTS[mod]
	_engine.stop()
	_engine.stream = ENGINES[mod]
	_let_off()
	_calm()


func release() -> void:
	super()
	if mod == &"wedge" and _pressure > 0.15:
		_hiss()
	_let_off()
	_calm()


func put_away() -> void:
	super()
	_let_off()
	_calm()


## The ring round the button shows how near the wedge is to winning.
func waiting() -> float:
	return _pressure if mod == &"wedge" else 0.0


func _bite(hit: Dictionary, spent: float) -> void:
	match mod:
		&"wedge":
			_drive(hit, spent)
		&"vibro":
			_shake(hit, spent)
		_:
			_chip(hit)


func _chip(hit: Dictionary) -> void:
	_blow = 1.0
	_count += 1
	var material := demolition.material_at(hit)
	var power: float = Tuning.value("machines")
	if material:
		var energy: float = ENERGY * power * BITE.get(material.hit_sound, 0.5)
		demolition.strike(hit, hit.way, energy, RADIUS, PUSH, true)
	elif demolition.dent(hit, ENERGY * power, true):
		material = (hit.collider as Thing).made_of
	else:  # the ground
		material = SOIL
	demolition.fx.grind(material, hit.position, hit.normal * 2.4, 4)
	if _count % 3 == 0:
		demolition.fx.sounds.play(material.hit_sound, hit.position, 0.5, 1.15)
	player.kick(0.26)


## Pressure grows as long as the wedge stays in one piece of the building, and starts from nothing in
## the next one.
func _drive(hit: Dictionary, spent: float) -> void:
	var spot := demolition.ride(hit)
	var material := demolition.material_at(hit)
	if material == null or not WEDGES.has(material.hit_sound):
		_give_up(hit, material)
		return
	if not _is_set_in(spot):
		if _pressure > 0.15:
			_hiss()
		_set_at = spot
		_pressure = 0.0
		_next_crack = 0.12
		_cracking = demolition.wrecking.round_wedge(hit)
	var fx := demolition.fx
	_pressure += spent * Tuning.value("machines") / WEDGES[material.hit_sound]
	fx.grind(
		material, hit.position, hit.normal * lerpf(0.6, 1.8, _pressure), 1 + int(3 * _pressure)
	)
	player.kick(0.08 + 0.16 * _pressure)
	demolition.canvas.tremble(hit.position, 0.002 * _pressure)
	if _pressure >= _next_crack:
		_next_crack += lerpf(0.22, 0.10, _pressure)
		demolition.wrecking.crack(hit, _cracking, _pressure)
		fx.strain(material, hit.position, true)
		Settings.buzz(20, 0.3 + 0.5 * _pressure)
	if _pressure < 1.0:
		return
	struck.emit()
	_worked = 0.0
	demolition.wrecking.burst(hit, _cracking)
	fx.sounds.play("burst", hit.position, 1.3, 1.0)
	fx.dust(material, hit.position, hit.normal * 1.6, 1.1, 6)
	fx.shaken.emit(hit.position, 0.4)
	player.kick(0.55)
	Settings.buzz(90, 1.0)
	_blow = 1.0
	_let_off()


## Whether it is still where the wedge was set.
func _is_set_in(spot: Dictionary) -> bool:
	if _set_at.is_empty() or _set_at.structure != spot.structure:
		return false
	var plan: Blueprint = (spot.structure as Structure).blueprint
	if plan.element[_set_at.shard] != plan.element[spot.shard]:
		return false
	return _cracking.has(spot.shard) and (_set_at.point as Vector3).distance_to(spot.point) < SLIPS


## The ground and steel do not crack: the valve opens at half pressure.
func _give_up(hit: Dictionary, material: DestructMaterial) -> void:
	_set_at = {}
	_pressure += 0.05
	player.kick(0.12)
	if material:
		demolition.fx.grind(material, hit.position, hit.normal, 1)
	if _pressure > 0.55:
		_hiss()
		_pressure = 0.0


func _hiss() -> void:
	var eyes := player.eyes()
	demolition.fx.sounds.play("valve", eyes.origin - eyes.basis.z * 0.6, 0.6, 1.0)


func _let_off() -> void:
	_pressure = 0.0
	_set_at = {}
	_cracking = PackedInt32Array()


func _calm() -> void:
	if demolition:
		demolition.canvas.tremble(Vector3.ZERO, 0.0)


func _shake(hit: Dictionary, spent: float) -> void:
	var material := demolition.material_at(hit)
	var tremor := demolition.tremor
	if material == null:
		demolition.dent(hit, ENERGY * 0.3, true)
		material = SOIL
		demolition.fx.grind(material, hit.position, hit.normal, 1)
		player.kick(0.2)
		return
	var gave := tremor.shake(hit, Tuning.value("machines"), spent)
	demolition.canvas.tremble(hit.position, TREMBLES * lerpf(0.35, 1.0, tremor.tension))
	_count += 1
	if _count % 4 == 0:
		demolition.fx.grind(material, hit.position, hit.normal * 0.8, 2)
	if gave > 3:
		_worked = 0.0
		struck.emit()
		demolition.fx.shaken.emit(hit.position, 0.3)
	player.kick(0.16 + 0.12 * tremor.tension)


func _physics_process(delta: float) -> void:
	super(delta)
	if mod == &"" or not trigger or not touch.is_empty():
		return
	if _pressure > 0.15:
		_hiss()
	_let_off()
	_calm()


func _pose() -> Transform3D:
	var pose := super()
	var shivers := 0.0022
	match mod:
		&"wedge":
			shivers = 0.0004 + 0.0022 * _pressure
			pose.origin.z -= 0.05 * _pressure * load
		&"vibro":
			shivers = 0.0030
	pose.origin += _tremble(0.0007 * speed + shivers * load)
	pose.origin.z += 0.012 * _blow
	return pose


func _run(delta: float) -> void:
	_blow = move_toward(_blow, 0.0, delta * (16.0 if mod == &"" else 5.0))
	_chisel.position.z = -0.022 * _blow
	var loud := lerpf(0.26, 0.62, load) * speed if visible else 0.0
	var pitch := lerpf(1.12, 0.96, load)
	match mod:
		&"wedge":
			_shown = lerpf(_shown, minf(_pressure, 1.0), 1.0 - exp(-14.0 * delta))
			_left.position.x = -SPREAD * _shown
			_right.position.x = SPREAD * _shown
			_core.position.z = -DRIVEN * _shown
			var trembles := randfn(0.0, 0.02) * _shown
			var turn := DIAL_FROM - (DIAL_TURNS * _shown) + trembles
			_needle.basis = Basis(DIAL_FACES, turn)
			loud *= 0.8 + 0.5 * _pressure
			pitch = 0.92 + 0.5 * _pressure
		&"vibro":
			_swing += delta * speed * 190.0
			_plate.position.z = _plate_at + sin(_swing) * SWINGS * speed
			pitch = lerpf(1.05, 0.92 + 0.12 * demolition.tremor.tension, load)
	_engine.run(loud, pitch, delta)
