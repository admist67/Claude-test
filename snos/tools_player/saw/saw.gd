extends PowerTool
## Chainsaw: goes through wood, only throws sparks from anything harder.

const POWER := 1050.0
## Share of its power that harms a material.
const BITE := {
	&"wood_hit": 1.0,
	&"glass_break": 1.0,
	&"slate_hit": 0.12,
	&"brick_hit": 0.05,
	&"concrete_hit": 0.02,
	&"metal_hit": 0.04,
}

## How the saw is held while it cuts nothing: so that the bar can be seen.
const AT_EASE := 0.35

## The tilt of the blade: 0 stands upright and cuts beams, a quarter turn lies flat and fells trees.
var _tilt := AT_EASE
var _wanted_tilt := AT_EASE
var _link := 0.0
var _grinds := false

@onready var _engine: Motor = $Engine
@onready var _chips: Motor = $Chips
@onready var _links: Array[Node3D] = [$Model/chain_a, $Model/chain_b]
@onready var _arms: Array[Node3D] = [$Model/left_arm, $Model/right_arm]


func _ready() -> void:
	super()
	_sink(["bar", "chain_a", "chain_b"])


func _bite(hit: Dictionary, spent: float) -> void:
	var material := demolition.material_at(hit)
	var normal: Vector3 = hit.normal
	if material == null:
		_grinds = demolition.dent(hit, POWER * spent, true)
		var ground: DestructMaterial = load("res://materials/destruct/brick.tres")
		var soil := Keg.STEEL if _grinds else ground
		demolition.fx.grind(soil, hit.position, normal + hit.way * -0.5, 2)
		player.kick(0.22)
		return
	var along := demolition.grain_at(hit)
	var across := _blade(along, hit.way)
	_grinds = material.chip != &"splinter"
	var power: float = POWER * Tuning.value("machines") * BITE.get(material.hit_sound, 0.05)
	demolition.saw(hit, across, power * spent)
	# Sawdust flies back along the bar, sparks do the same.
	var back: Vector3 = (-hit.way + Vector3.DOWN * 0.4 + across * 0.25) * 2.2
	demolition.fx.grind(material, hit.position, back, 5 if _grinds else 4)
	if _grinds:
		demolition.fx.sounds.play(material.hit_sound, hit.position, 0.35, 1.5)
	player.kick(0.30 if _grinds else 0.17)


## Turns the saw square to the grain and returns what its blade is square to.
func _blade(along: Vector3, way: Vector3) -> Vector3:
	var eyes := player.eyes()
	var flat := along - way * along.dot(way)
	if flat.length() < 0.35:
		return Basis(way, _tilt) * eyes.basis.x
	flat = flat.normalized()
	# The blade has two sides, so half a turn is the same: take the one the hands can do.
	var tilt := atan2(flat.dot(eyes.basis.y), flat.dot(eyes.basis.x))
	_wanted_tilt = wrapf(tilt, -PI * 0.25, PI * 0.75)
	return flat


func _pose() -> Transform3D:
	var pose := super()
	pose.basis = pose.basis * Basis(Vector3.BACK, _tilt)
	for arm in _arms:  # the saw turns in the hands, the elbows stay down
		arm.basis = Basis(Vector3.BACK, -_tilt * 0.9)
	# Lying on its side the saw is held a little lower, so that it does not hide the cut.
	pose.origin += Vector3(0.02, -0.05, 0.0) * sin(_tilt)
	pose.origin += _tremble(0.0012 * speed + 0.0022 * load)
	return pose


func _run(delta: float) -> void:
	if touch.is_empty():
		_wanted_tilt = AT_EASE
	_tilt = lerpf(_tilt, _wanted_tilt, 1.0 - exp(-9.0 * delta))
	var loud := 0.0
	if visible:
		loud = lerpf(0.09, 0.40, speed)
	_engine.run(loud, lerpf(0.42, 1.12, speed) - 0.24 * load, delta)
	_chips.run(0.34 * load if visible and touch else 0.0, 0.7 if _grinds else 1.0, delta)
	_link += speed * delta * 60.0
	if _link >= 1.0:  # every second link in turn: the chain seems to run
		_link = 0.0
		_links[0].visible = not _links[0].visible
	_links[1].visible = not _links[0].visible or speed < 0.05
	if speed < 0.05:
		_links[0].visible = true
