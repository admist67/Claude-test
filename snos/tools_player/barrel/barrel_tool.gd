extends PlayerTool
## Barrels with a fuse: put them down one after another, powder falls behind the player from the
## first of them on; the red button lights the end at the feet, and the fire runs back. Those on
## tyres are pushed off with the fuse alight and need neither powder nor match.

signal count_changed(count: int)

enum { BARREL, CAN, MATCH }

const MOST := 10
const REACH := 3.0
const PAUSE := 0.55
const KEG := preload("res://tools_player/barrel/keg.tscn")
const GRAVEL := preload("res://tools_player/barrel/gravel_keg.tscn")
const ROLLING := preload("res://tools_player/barrel/rolling_keg.tscn")
const TRAIL := preload("res://tools_player/barrel/powder_trail.tscn")
## The body of a barrel, and how high above the ground it may be let go.
const WIDE := 0.225
const TALL := 0.6
const LIFTS: Array[float] = [0.02, 0.12, 0.25]
## Seconds between two that roll, and where one leaves the hands: metres ahead of the player, as
## far as there is room, and above the feet.
const PUSHES := 1.0
const AHEAD: Array[float] = [1.05, 0.8, 0.6]
const HIGH := 0.42
## Powder this near leads to a new barrel; so near to its foot the fire takes it.
const JOINS := 3.4
const CATCHES := 0.8
const FOOT := 0.24
## So near to the end of a line it goes on under the feet, so far away it is given up.
const RESUMES := 0.7
const LOST := 5.0
## A hop is no gap in the powder.
const HOP := 0.75
## Seconds: from the match to the fire, and what a barrel without powder still has.
const STRIKES := 0.42
const BARE := 1.3
const HOLDS: Array[Vector3] = [
	Vector3(0.10, -0.78, -0.65), Vector3(0.24, -0.17, -0.56), Vector3(-0.17, -0.17, -0.44)
]
const TURNS: Array[Vector3] = [Vector3(0.12, 0, 0), Vector3(-0.35, 0.3, 0.1), Vector3.ZERO]
## Where powder leaves the can.
const SPOUT := Vector3(0.0, 0.035, -0.215)
## How fast one thing goes down and the next one comes up, and how far down.
const SWAPS := 7.0
const DOWN := 0.55

var _kegs: Array[Keg] = []
var _wanted := false
var _since := 9.0
var _match := 9.0
var _lights := false
var _told := 0
var _trail: PowderTrail
## The last powder under the feet, or -1, and the place up to which it was poured.
var _pen := -1
var _tip := Vector3.ZERO
var _walks := 0.0
var _in_hand := BARREL
var _shown := 1.0

@onready var _things: Array[Node3D] = [$Model, $Can, $Match]
@onready var _arms: Array[Node3D] = [null, $Can/right_arm, $Match/left_arm]
@onready var _flame: Node3D = $Match/Flame
@onready var _pour: Motor = $Pour


func _ready() -> void:
	for thing in _things:
		SurfaceLibrary.dress(thing, true)


func fit(modification: StringName) -> void:
	super(modification)
	_wanted = false


func press() -> void:
	_wanted = _kegs.size() < MOST and _since >= _pause()


func waiting() -> float:
	return clampf(1.0 - _since / _pause(), 0.0, 1.0)


func _pause() -> float:
	return PUSHES if mod == &"rolling" else PAUSE


func put_away() -> void:
	super()
	_pen = -1


## Barrels that wait for the match.
func count() -> int:
	if _trail and _trail.burning():
		return 0
	var ready := 0
	for keg in _kegs:
		if not keg.burning():
			ready += 1
	return ready


## The red button.
func detonate() -> void:
	if count() == 0 or _match < STRIKES:
		return
	_match = 0.0
	_lights = true
	struck.emit()
	demolition.fx.sounds.play("strike", player.eyes().origin - player.eyes().basis.z, 0.9)
	Settings.buzz(25, 0.4)


func clear() -> void:
	for keg in _kegs:
		keg.queue_free()
	_kegs.clear()
	if _trail:
		_trail.clear()
	_pen = -1
	_wanted = false
	_lights = false
	_tell()


func _burns() -> bool:
	if _trail and _trail.burning():
		return true
	for keg in _kegs:
		if keg.burning():
			return true
	return false


func _tell() -> void:
	if _told != count():
		_told = count()
		count_changed.emit(_told)


func _physics_process(_delta: float) -> void:
	if _wanted:
		_wanted = false
		if mod == &"rolling":
			_push_off()
		else:
			_place()
	if _lights and _match >= STRIKES:
		_lights = false
		_light()
	elif visible and not _lights and mod != &"rolling":
		_pour_behind()
	_tell()


func _place() -> void:
	var spot := _spot()
	if spot == Vector3.INF:
		_refuse()
		return
	_since = 0.0
	var eyes := player.eyes()
	var turn := atan2(eyes.origin.x - spot.x, eyes.origin.z - spot.z) + randf_range(-0.35, 0.35)
	var keg: Keg = (GRAVEL if mod == &"gravel" else KEG).instantiate()
	keg.stand(demolition, Transform3D(Basis(Vector3.UP, turn), spot))
	_remember(keg)
	demolition.fx.sounds.play("barrel_set", spot, 1.0)
	player.kick(0.1)
	Settings.buzz(25, 0.5)
	_lead_to(spot)


func _refuse() -> void:
	_since = _pause() * 0.5
	demolition.fx.sounds.play("barrel_set", player.eyes().origin, 0.25, 1.5)


func _remember(keg: Keg) -> void:
	_kegs.append(keg)
	keg.tree_exiting.connect(func() -> void: _kegs.erase(keg))


## Lets one roll the way the player looks.
func _push_off() -> void:
	var look := -player.eyes().basis.z
	var way := Vector3(look.x, 0, look.z).normalized()
	var axle := way.cross(Vector3.UP)
	var lies := Basis(way, axle, way.cross(axle))
	var wheel := CylinderShape3D.new()
	wheel.radius = RollingKeg.AXLE
	wheel.height = TALL
	var room := PhysicsShapeQueryParameters3D.new()
	room.shape = wheel
	room.collision_mask = 1 | Structure.LAYER | Demolition.BIG_LAYER
	for ahead in AHEAD:
		var middle := player.global_position + way * ahead + Vector3.UP * HIGH
		room.transform = Transform3D(lies, middle)
		if get_world_3d().direct_space_state.intersect_shape(room, 1):
			continue
		_since = 0.0
		struck.emit()
		var keg: RollingKeg = ROLLING.instantiate()
		keg.roll(demolition, Transform3D(lies, middle - axle * TALL * 0.5), way)
		_remember(keg)
		demolition.fx.sounds.play("barrel_set", middle, 0.8, 0.85)
		player.kick(0.25)
		Settings.buzz(35, 0.6)
		return
	_refuse()


## Where a barrel can stand: at what the player looks at, or as near to it as there is room.
func _spot() -> Vector3:
	var eyes := player.eyes()
	var way := -eyes.basis.z
	var flat := Vector3(way.x, 0, way.z).normalized()
	var hit := player.aim(REACH)
	var at := eyes.origin + way * REACH * 0.75
	if hit:
		at = hit.position + hit.normal * (0.1 if hit.normal.y > 0.6 else WIDE + 0.03)
	var space := get_world_3d().direct_space_state
	var body := PhysicsShapeQueryParameters3D.new()
	var wall := CylinderShape3D.new()
	wall.radius = WIDE
	wall.height = TALL
	body.shape = wall
	body.collision_mask = 1 | Structure.LAYER | Demolition.BIG_LAYER | Demolition.PLAYER_LAYER
	for step in 8:
		var from := at - flat * 0.2 * step
		var down := PhysicsRayQueryParameters3D.create(
			from + Vector3.UP * 0.1, from + Vector3.DOWN * 3.0, 1 | Structure.LAYER | 4
		)
		var ground := space.intersect_ray(down)
		if ground.is_empty() or ground.normal.y < 0.6:
			continue
		for lift in LIFTS:
			var foot: Vector3 = ground.position + Vector3.UP * lift
			body.transform = Transform3D(Basis.IDENTITY, foot + Vector3.UP * (TALL * 0.5 + 0.02))
			if space.intersect_shape(body, 1).is_empty():
				return foot
	return Vector3.INF


## Joins a new barrel to the powder that lies here, or begins a line at its foot.
func _lead_to(spot: Vector3) -> void:
	if _trail == null:
		_trail = TRAIL.instantiate()
		_trail.start(demolition)
		_trail.reached.connect(_on_fire)
	var from := _trail.near(spot, JOINS)
	var back := player.global_position - spot
	back.y = 0.0
	if from < 0:
		_tip = spot + back.normalized() * FOOT
		_pen = _trail.pour(_tip, -1)
		return
	var start := _trail.place_of(from)
	var way := spot - start
	way.y = 0.0
	var steps := int((way.length() - FOOT) / PowderTrail.STEP)
	for i in steps:
		var next := start + way.normalized() * PowderTrail.STEP * (i + 1)
		next.y = lerpf(start.y, spot.y, float(i + 1) / steps)
		var point := _trail.pour(next, from)
		if point >= 0:
			from = point


func _pour_behind() -> void:
	if _trail == null:
		return
	var feet := player.global_position
	if _pen < 0 or not _trail.waits(_pen):
		_pen = _trail.near(feet, RESUMES)
		if _pen >= 0:
			_tip = _trail.place_of(_pen)
		return
	var way := feet - _tip
	if way.length() > LOST:
		_pen = -1
		return
	way.y = 0.0
	var steps := mini(int(way.length() / PowderTrail.STEP), 8)
	for i in steps:
		_tip += way.normalized() * PowderTrail.STEP
		_tip.y = feet.y
		var joined := _pen if _tip.distance_to(_trail.place_of(_pen)) < HOP else -1
		var point := _trail.pour(_tip, joined)
		if point >= 0:
			_pen = point
			_walks = 0.45


func _light() -> void:
	var bare: Array[Keg] = []
	for keg in _kegs:
		if _trail.near(keg.global_position, CATCHES) < 0:
			bare.append(keg)
	_trail.light_all(_pen if _pen >= 0 and _trail.waits(_pen) else -1)
	_pen = -1
	for keg in bare:
		keg.light(BARE)


func _on_fire(at: Vector3) -> void:
	for keg in _kegs:
		if keg.global_position.distance_to(at) < CATCHES:
			keg.light(Keg.FUSE)


func _process(delta: float) -> void:
	_since += delta
	_match += delta
	_walks = maxf(_walks - delta, 0.0)
	var pours := visible and _walks > 0.0
	_pour.run(0.22 if pours else 0.0, 1.0, delta)
	var want := BARREL
	if _match < STRIKES + 0.35:
		want = MATCH
	elif _kegs.size() >= MOST or (_walks > 0.0 and _since > PAUSE):
		want = CAN
	# While it burns there is something better to look at than the next barrel.
	var free := _since < PAUSE or mod == &"rolling" or not _burns()
	var up := _in_hand == want and (want != BARREL or free)
	_shown = move_toward(_shown, 1.0 if up else 0.0, delta * SWAPS)
	if _shown <= 0.0:
		_in_hand = want
	var sway := _sway(delta)
	for i in _things.size():
		_things[i].visible = i == _in_hand
	var pose := Transform3D(Basis.from_euler(TURNS[_in_hand]), HOLDS[_in_hand])
	pose.origin.y -= DOWN * (1.0 - smoothstep(0.0, 1.0, _shown))
	match _in_hand:
		BARREL:
			if mod == &"rolling":  # it leaves the hands, the next one comes up from below
				var gone := smoothstep(0.0, 0.14, _since)
				gone *= 1.0 - smoothstep(PUSHES * 0.45, PUSHES, _since)
				pose.origin += Vector3(0, -0.75, -0.25) * gone
			else:
				var put := sin(clampf(_since / PAUSE, 0.0, 1.0) * PI)
				pose.origin += Vector3(-0.05, -0.30, -0.35) * put
		CAN:
			var beat := Time.get_ticks_msec() * 0.001
			var tilt := smoothstep(0.0, 0.3, _walks)
			pose.basis *= Basis(Vector3.RIGHT, (sin(beat * 9.0) * 0.05 - 0.55) * tilt)
			if tilt > 0.5 and _shown > 0.9 and Engine.get_process_frames() % 2 == 0:
				var place := player.eyes() * sway * pose
				demolition.fx.grains(place * SPOUT, -place.basis.z * 0.5 + player.velocity)
		MATCH:
			var bend := smoothstep(STRIKES * 0.4, STRIKES, _match)
			pose.origin += Vector3(0.05, -0.10, -0.08) * bend
			pose.basis = pose.basis * Basis(Vector3.RIGHT, -0.7 * bend)
			_flame.visible = _match > 0.1
			_flame.scale = Vector3.ONE * randf_range(0.85, 1.15)
	_things[_in_hand].transform = sway * pose
	if _arms[_in_hand]:  # the hand turns, the elbow stays down
		_arms[_in_hand].basis = pose.basis.inverse()
