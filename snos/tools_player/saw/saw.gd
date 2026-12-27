extends PowerTool
## Chainsaw: goes through wood, only throws sparks from anything harder. With a diamond chain it goes
## through stone, on a pole it reaches what is high.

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
## The same with diamonds instead of teeth, and the share of the work that shakes the wall: the cut
## is a clean one.
const STONE_BITE := {
	&"wood_hit": 0.4,
	&"glass_break": 1.0,
	&"slate_hit": 0.8,
	&"brick_hit": 1.0,
	&"concrete_hit": 1.7,
	&"metal_hit": 0.04,
}
const STEADY := 0.05
## The cut in stone follows the eyes once they have moved so far, metres.
const FOLLOWS := 0.07
const IN_WOOD := preload("res://audio/saw_bite_0.wav")
const IN_STONE := preload("res://audio/saw_stone_0.wav")

const POLE_REACH := 5.6
const POLE_POWER := 0.85

## How the saw is held while it cuts nothing: so that the bar can be seen.
const AT_EASE := 0.35

## The tilt of the blade: 0 stands upright and cuts beams, a quarter turn lies flat and fells trees.
var _tilt := AT_EASE
var _wanted_tilt := AT_EASE
var _link := 0.0
var _grinds := false
var _across := Vector3.RIGHT
var _cut: StoneCut

@onready var _engine: Motor = $Engine
@onready var _chips: Motor = $Chips
@onready var _arms: Array[Node3D] = [$Model/left_arm, $Model/right_arm]
@onready var _left: Node3D = $Model/left
@onready var _left_at := _left.transform
@onready var _left_arm: Node3D = $Model/left_arm
@onready var _left_arm_at := _left_arm.transform
@onready var _links := _links_of(&"")
@onready var _pole: SawPole = $Model/Mods/pole
@onready var _reach := reach


func _ready() -> void:
	super()
	_sink(["bar"])
	for whose: StringName in [&"", &"diamond", &"pole"]:
		for links in _links_of(whose):
			_sink([String(_model.get_path_to(links))])
	for part in _pole.get_children():
		_sink([String(_model.get_path_to(part))])


func fit(modification: StringName) -> void:
	super(modification)
	reach = POLE_REACH if mod == &"pole" else _reach
	_links = _links_of(mod)
	_chips.stream = IN_STONE if mod == &"diamond" else IN_WOOD
	_pole.push_together()
	var on_pole := mod == &"pole"
	_left.transform = SawPole.left_hand() * _left_at if on_pole else _left_at
	_left_arm.transform = SawPole.left_arm() if on_pole else _left_arm_at


func clear() -> void:
	if _cut:
		_cut.clear()


## Two halves of the chain that are seen in turn.
func _links_of(whose: StringName) -> Array[Node3D]:
	match whose:
		&"diamond":
			return [$Model/Mods/diamond/diamond_a, $Model/Mods/diamond/diamond_b]
		&"pole":
			return [
				$Model/Mods/pole/pole_head/pole_links_a, $Model/Mods/pole/pole_head/pole_links_b
			]
	return [$Model/chain_a, $Model/chain_b]


func press() -> void:
	super()
	if _cut:
		_cut.lift()


## The pole takes wires down, too.
func _feel() -> Dictionary:
	var hit := super()
	if mod != &"pole":
		return hit
	var eyes := player.eyes()
	var far := reach if hit.is_empty() else eyes.origin.distance_to(hit.position)
	for wires: Wires in get_tree().get_nodes_in_group(Wires.GROUP):
		var wire := wires.look_at_wire(eyes.origin, -eyes.basis.z, far)
		if wire:
			wire.wires = wires
			return wire
	return hit


func _snip(hit: Dictionary) -> void:
	(hit.wires as Wires).cut(hit)
	var fx := demolition.fx
	fx.ricochet(hit.position, Vector3.UP)
	fx.sounds.play("metal_hit", hit.position, 0.6, 1.7)
	_grinds = true
	player.kick(0.25)


func _bite(hit: Dictionary, spent: float) -> void:
	if mod == &"pole" and not _pole.arrived:
		return
	if hit.has("wires"):
		_snip(hit)
		return
	var material := demolition.material_at(hit)
	var normal: Vector3 = hit.normal
	if material == null:
		_grinds = demolition.dent(hit, POWER * spent, true)
		var ground: DestructMaterial = load("res://materials/destruct/brick.tres")
		var soil := (hit.collider as Thing).made_of if _grinds else ground
		demolition.fx.grind(soil, hit.position, normal + hit.way * -0.5, 2)
		player.kick(0.22)
		return
	if mod == &"diamond" and material.chip == &"crumb":
		_cut_stone(hit, spent, material)
		return
	var along := demolition.grain_at(hit)
	var across := _blade(along, hit.way)
	_grinds = material.chip != &"splinter"
	demolition.saw(hit, across, _power_in(material) * spent)
	# Sawdust flies back along the bar, sparks do the same.
	var back: Vector3 = (-hit.way + Vector3.DOWN * 0.4 + across * 0.25) * 2.2
	demolition.fx.grind(material, hit.position, back, 5 if _grinds else 4)
	if _grinds:
		demolition.fx.sounds.play(material.hit_sound, hit.position, 0.35, 1.5)
	player.kick(0.30 if _grinds else 0.17)


func _power_in(material: DestructMaterial) -> float:
	var bite := STONE_BITE if mod == &"diamond" else BITE
	var part: float = bite.get(material.hit_sound, 0.05)
	return POWER * Tuning.value("machines") * part * (POLE_POWER if mod == &"pole" else 1.0)


## The blade goes where the eyes go. Water and wet grit run out, and a line stays.
func _cut_stone(hit: Dictionary, spent: float, material: DestructMaterial) -> void:
	if _cut == null:
		_cut = StoneCut.new()
		demolition.add_child(_cut)
	var moved := _cut.moved(hit.position)
	if moved == Vector3.ZERO:
		_wanted_tilt = 0.0
		_across = player.eyes().basis.x
	elif moved.length() > FOLLOWS:
		_across = _blade(moved.cross(hit.way).normalized(), hit.way)
	_grinds = false
	var spot := demolition.ride(hit)
	demolition.saw(hit, _across, _power_in(material) * spent, STEADY)
	_cut.draw(spot, hit.position, hit.normal, _across)
	demolition.fx.grind(material, hit.position, hit.normal * 1.6 + Vector3.DOWN * 0.6, 4, true)
	player.kick(0.20)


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
	if mod == &"pole":
		return _pole.held().translated(_tremble(0.0010 * speed + 0.0014 * load))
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
	var at_work := visible and not touch.is_empty()
	if mod == &"pole":
		var target: Variant = null
		if at_work:
			target = player.eyes().affine_inverse() * (touch.position as Vector3)
		_pole.point_at(target, _tilt, delta)
		at_work = at_work and _pole.arrived
	var loud := 0.0
	if visible:
		loud = lerpf(0.09, 0.40, speed)
	var labours := 0.38 if mod == &"diamond" else 0.24
	_engine.run(loud, lerpf(0.42, 1.12, speed) - labours * load, delta)
	_chips.run(0.34 * load if at_work else 0.0, 0.7 if _grinds else 1.0, delta)
	_link += speed * delta * 60.0
	if _link >= 1.0:  # every second link in turn: the chain seems to run
		_link = 0.0
		_links[0].visible = not _links[0].visible
	_links[1].visible = not _links[0].visible or speed < 0.05
	if speed < 0.05:
		_links[0].visible = true
