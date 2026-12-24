class_name Backdrop
extends Node3D
## The living picture behind the main menu: a corner of the village made of the real buildings.
## Now and then one of them really comes down, and after a calm while all stands again.

## Everything stands and the camera has begun to drift.
signal ready_to_show
## The view should close for a moment: the village is put back in order behind it.
signal cutting(seconds: float)

const AREA := Rect2(-34, -70, 76, 84)
## [building, x, z, degrees, paint]; paints and names are those of the village.
const THINGS := [
	["izba", 5.2, -19.5, -14, "old_house"],
	["tower", 13.4, -27.0, 0, ""],
	["shed", 13.6, -13.4, -24, ""],
	["fence_picket", -0.2, -11.6, -4, "grey"],
	["gate_small", 4.6, -11.9, -4, "grey"],
	["fence_picket", 5.8, -12.0, -4, "grey"],
	["pole", 0.6, 8.0, 0, ""],
	["pole_lamp", 0.5, -15.2, 0, ""],
	["pole", 1.6, -35.0, 0, ""],
	["pole", 2.6, -56.0, 0, ""],
	["birch", 17.6, -8.6, 40, ""],
	["linden", 0.2, -23.0, 0, ""],
	["haystack", -10.0, -18.0, 0, ""],
	["fence_rails", -12.0, -13.6, 4, ""],
	["fence_rails", -7.2, -13.9, 4, ""],
	["woodpile", 10.2, -14.6, -20, ""],
	["bush", 8.6, -13.2, 0, ""],
	["well", 8.6, -9.8, 24, ""],
]
## The light of the village a little later in the evening.
const LATER := {
	"azimuth": -112.0,
	"elevation": 13.0,
	"energy": 3.5,
	"fog_density": 0.0075,
}
const TUFTS := 2600
## So many of each kind near the camera, where one sees single blades.
const NEAR := {"tuft": 420, "meadow": 90, "nettle": 16, "flowers": 14}
const MEADOW := Rect2(-9, -11, 22, 11)
const WOODS := 90
const EYES := Vector3(0.6, 1.75, 1.6)
const TARGET := Vector3(4.4, 4.3, -20.0)
## The camera drifts this far to both sides, and a whole swing takes so many seconds.
const DRIFT := Vector3(0.75, 0.10, 0.0)
const SWING := 38.0
## Seconds of calm before something falls, and to look at what is left of it.
const CALM := Vector2(9.0, 15.0)
const AFTERMATH := 9.0
const CUT := 0.45
const SLOW := 0.3

## False while the menu covers the picture: then nothing falls and nothing is drawn.
var shown := true:
	set(value):
		shown = value
		get_viewport().disable_3d = not value

var _greenery := Greenery.new()
var _random := RandomNumberGenerator.new()
var _wires: Wires
var _standing: Array[Structure] = []
var _time := 0.0
var _leaning := 0.0
var _act := 0
var _drifts := false

@onready var _site: Worksite = $Demolition
@onready var _camera: Camera3D = $Camera
@onready var _keeper: FrameKeeper = $FrameKeeper


func _ready() -> void:
	_random.seed = 3
	var ground: ShaderMaterial = SurfaceLibrary.solid("ground")
	var look := StyleVariants.named("golden").duplicate()
	look.merge(LATER, true)
	($Daylight as Daylight).apply(look, ground)
	($Ground as MeshInstance3D).material_override = ground
	_camera.look_at_from_position(EYES, TARGET)
	_keeper.demolition = _site
	_keeper.sun = $Daylight/Sun
	_site.process_mode = Node.PROCESS_MODE_DISABLED
	await _build(ground)
	_site.process_mode = Node.PROCESS_MODE_INHERIT
	_drifts = true
	ready_to_show.emit()
	_play()


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	get_viewport().disable_3d = false


## One thing per frame, so that the buttons in front never stop.
func _build(ground: ShaderMaterial) -> void:
	var yard := YardMap.new(AREA)
	for thing: Array in THINGS:
		await get_tree().process_frame
		var turn := Basis(Vector3.UP, deg_to_rad(thing[3]))
		var at := Transform3D(turn, Vector3(thing[1], 0, thing[2]))
		var structure := _site.add_building(thing[0], at, VillageLayout.PAINTS[thing[4]])
		_standing.append(structure)
		yard.take(structure.box.grow(-0.1))
	yard.path(Vector2(5.2, -11.9), Vector2(5.4, -15.0), 1.0)
	yard.path(Vector2(5.2, -11.0), Vector2(0.0, -7.5), 1.0)
	yard.path(Vector2(6.0, -12.4), Vector2(12.0, -11.4), 0.9)
	yard.show_on(ground)
	_site.finish_map()
	_hang_wires()
	add_child(_greenery)
	await _grow(yard)
	_site.blasted.connect(_greenery.mow)
	_keeper.map = _greenery
	_keeper.take_quality()


func _hang_wires() -> void:
	_wires = Wires.new(_site)
	add_child(_wires)
	var poles: Array[Structure] = []
	for i in THINGS.size():
		if (THINGS[i][0] as String).begins_with("pole"):
			poles.append(_standing[i])
	for i in poles.size() - 1:
		for spot in VillageLayout.INSULATORS:
			_wires.hang(_on(poles[i], spot), _on(poles[i + 1], spot), 0.6)
	var house := _standing[0]
	var gable := house.ride_nearest(house.place * Vector3(-1.2, 4.7, 3.4))
	_wires.hang(_on(poles[1], VillageLayout.INSULATORS[2]), gable, 0.35)


func _on(pole: Structure, spot: Vector3) -> Dictionary:
	return pole.ride_nearest(pole.place * spot)


func _grow(yard: YardMap) -> void:
	var road := func(z: float) -> float: return -0.71 + 0.9 * sin(z * 0.055 + 0.4)
	for i in TUFTS:
		if i % 200 == 199:
			await get_tree().process_frame
		var at := _somewhere(AREA)
		if absf(at.x - road.call(at.y)) > 2.2 and yard.grows_at(at):
			_plant("tuft", at, 0.9)
	for kind: String in NEAR:
		for i in NEAR[kind]:
			var at := _somewhere(MEADOW)
			if absf(at.x - road.call(at.y)) > 2.2 and yard.grows_at(at):
				_plant(kind, at, 0.9)
	_greenery.grow("tuft", _mesh_of("res://maps/village/style/grass_1.glb"), 36.0)
	for kind: String in ["meadow", "nettle", "flowers"]:
		_greenery.grow(kind, _mesh_of("res://maps/village/plants/%s.glb" % kind), 30.0)
	var kinds: Array[String] = ["birch_far", "linden_far", "poplar_far"]
	for i in WOODS:
		var angle := _random.randf_range(-1.25, 1.25)
		var far := _random.randf_range(56.0, 104.0)
		_plant(kinds[i % 3], Vector2(sin(angle), -cos(angle)) * far, 1.3)
	for kind in kinds:
		await get_tree().process_frame
		var plan := Blueprint.read(kind)
		ShardCanvas.make_meshes(plan)
		var whole := Vector2i(0, 1)
		var mesh: ArrayMesh = plan.meshes[whole].duplicate()
		for i in mesh.get_surface_count():
			mesh.surface_set_material(i, SurfaceLibrary.solid(plan.mesh_surfaces[whole][i]))
		_greenery.grow(kind, mesh, 0.0)


func _mesh_of(path: String) -> Mesh:
	var source: Node3D = load(path).instantiate()
	var mesh := (source.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	source.free()
	SurfaceLibrary.dress_mesh(mesh)
	return mesh


func _somewhere(area: Rect2) -> Vector2:
	return area.position + area.size * Vector2(_random.randf(), _random.randf())


func _plant(kind: String, at: Vector2, size: float) -> void:
	var turn := Basis(Vector3.UP, _random.randf() * TAU)
	var grown := turn.scaled(Vector3.ONE * size * _random.randf_range(0.8, 1.15))
	_greenery.plant(kind, Transform3D(grown, Vector3(at.x, 0, at.y)))


## Another screen has come in: the view steps aside a little.
func lean(to: float) -> void:
	Look.motion(self).tween_property(self, "_leaning", to, 0.7)


func _process(delta: float) -> void:
	if _drifts:
		_time += delta / Engine.time_scale
	var swing := sin(_time * TAU / SWING)
	var from := EYES + Vector3(swing * DRIFT.x + _leaning, sin(_time * 0.21) * DRIFT.y, 0)
	_camera.look_at_from_position(from, TARGET)


func _play() -> void:
	var acts: Array[Callable] = [_shoot_the_shed, _fell_the_tower]
	while true:
		await _calm(_random.randf_range(CALM.x, CALM.y))
		await acts[_act].call()
		_act = (_act + 1) % acts.size()
		await _calm(AFTERMATH)
		cutting.emit(CUT)
		await _pause(CUT)
		_site.restore()
		_greenery.restore()
		_wires.restore()


## Seconds that only count while somebody sees the picture.
func _calm(seconds: float) -> void:
	var left := seconds
	while left > 0.0:
		await get_tree().process_frame
		if shown:
			left -= get_process_delta_time() / Engine.time_scale


func _pause(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


## A ball to try it, then two rockets from somewhere behind the one who looks.
func _shoot_the_shed() -> void:
	var from := Vector3(-3.0, 3.0, 12.0)
	var ball := _fire("res://tools_player/cannon/ball.tscn", from, Vector3(12.3, 1.3, -12.4), 52.0)
	ball.gravity = 9.8
	_site.fx.sounds.play("cannon_shot", from + Vector3(0, 0, 14), 1.0)
	await _pause(2.2)
	for aim: Vector3 in [Vector3(12.4, 0.9, -12.2), Vector3(14.6, 1.0, -12.8)]:
		_fire("res://tools_player/rocket/flying_rocket.tscn", from, aim, 18.0)
		_site.fx.sounds.play("rocket_shot", from + Vector3(0, 0, 8), 1.0)
		await _pause(1.4)


func _fire(what: String, from: Vector3, aim: Vector3, speed: float) -> Projectile:
	var shot: Projectile = (load(what) as PackedScene).instantiate()
	shot.launch(_site, from, (aim - from).normalized() * speed)
	return shot


## The water tower goes over to the right, against the open sky and in slow motion. With charges
## farther round its foot it sometimes stayed up, and stronger ones let it burst where it stood.
func _fell_the_tower() -> void:
	var tower := _standing[1]
	Engine.time_scale = 0.5
	for side: float in [-0.9, 0.0, 0.9]:
		await get_tree().physics_frame
		var foot := tower.middle * Vector3(1, 0, 1) + Vector3(sin(side), 0, cos(side))
		_site.explode(foot + Vector3.UP * 1.2, 90000.0, 3.0, 9.0)
	Engine.time_scale = SLOW
	await _pause(8.0)
	var back := Look.motion(self)
	back.tween_method(func(pace: float) -> void: Engine.time_scale = pace, SLOW, 1.0, 1.5)
	await back.finished
