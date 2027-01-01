class_name Fx
extends Node3D
## Everything seen and heard around a break: dust, chips, sparks, fire, soot, sounds, shaking.

## Asks the camera to shake and the phone to buzz. `power` is 1 for a charge next to you.
signal shaken(at: Vector3, power: float)

const SCORCHES := 12
const PUFFS_PER_TICK := 14
const BIG_BLAST := 3.2
const SMOKE := Color(0.42, 0.40, 0.38, 0.55)

## Pieces that still draw a streak.
var smoking: Array[Debris] = []
## 1 when all is smooth, 0 when the phone struggles, see FrameKeeper.
var ease := 1.0
var _puffs: ParticlePool
var _flames: ParticlePool
var _chips: Dictionary[StringName, ParticlePool] = {}
var _scorches: Array[MeshInstance3D] = []
var _next_scorch := 0
var _budget := 0
## Frames the flash is kept faintly lit at the start, so that its shaders are ready in time.
var _warm_up := 20
var _rumbled := 0.0
## Tick from which a machine may raise dust again.
var _ground_at := 0

@onready var sounds: SoundPool = $Sounds
@onready var _flash: OmniLight3D = $Flash


func _ready() -> void:
	var smoke := ShaderMaterial.new()
	smoke.shader = load("res://effects/puff.gdshader")
	smoke.set_shader_parameter("puffs", load("res://effects/puffs.webp"))
	var sprite := QuadMesh.new()
	var air := {"gravity": -0.12, "drag": 1.6, "swirl": 0.5, "tumble": 0.0, "ground": 0.15}
	_puffs = _pool(420, sprite, smoke, air)
	# Fire has a pool of its own: in a chain of blasts the dust of the first ones would take it all.
	_flames = _pool(240, sprite.duplicate(), smoke.duplicate(), air)
	var chip := ShaderMaterial.new()
	chip.shader = load("res://effects/chip.gdshader")
	_chips[&"crumb"] = _pool(700, _lump(Vector3(1.0, 0.75, 0.85)), chip, {"bounce": 0.25})
	_chips[&"splinter"] = _pool(500, _lump(Vector3(0.22, 0.13, 2.6)), chip, {"bounce": 0.3})
	_chips[&"glass"] = _pool(600, _flake(), chip, {"bounce": 0.35, "tumble": 14.0})
	var spark := ShaderMaterial.new()
	spark.shader = load("res://effects/spark.gdshader")
	var streak := BoxMesh.new()
	streak.size = Vector3(0.12, 0.12, 2.4)
	_chips[&"spark"] = _pool(200, streak, spark, {"bounce": 0.5, "tumble": 0.0, "drag": 0.8})
	var wet := ShaderMaterial.new()
	wet.shader = load("res://effects/drop.gdshader")
	var drop := BoxMesh.new()
	drop.size = Vector3(0.2, 0.2, 1.6)
	_chips[&"drop"] = _pool(140, drop, wet, {"bounce": 0.1, "tumble": 0.0})
	_make_scorches()


func _physics_process(delta: float) -> void:
	_budget = PUFFS_PER_TICK
	_rumbled = maxf(_rumbled - delta, 0.0)
	_flash.light_energy = move_toward(_flash.light_energy, 0.0, delta * 90.0)
	_warm_up = maxi(_warm_up - 1, 0)
	_flash.visible = _flash.light_energy > 0.0 or _warm_up > 0


func restore() -> void:
	for mark in _scorches:
		mark.visible = false


## A tool struck a surface.
func hit(material: DestructMaterial, at: Vector3, normal: Vector3, energy: float) -> void:
	var power := clampf(energy / 900.0, 0.3, 2.5)
	_crumbs(material, at + normal * 0.03, normal * 2.6 * power, 10 + int(8 * power), 1.0)
	dust(material, at + normal * 0.08, normal * 0.9, 0.55 * power, 3)
	sounds.play(material.hit_sound, at, 1.1, 1.0)


## A machine works on a surface, many times a second: little of everything and no sound. `wet` is
## for one that is cooled with water.
func grind(
	material: DestructMaterial, at: Vector3, push: Vector3, count: int, wet := false
) -> void:
	if wet:
		for i in _affordable(count):
			var fly := push * randf_range(0.5, 1.6) + _around() * 0.8
			var life := randf_range(0.25, 0.6)
			_chips[&"drop"].throw_along(at, fly, Color.WHITE, life, randf_range(0.012, 0.03))
	else:
		_crumbs(material, at, push, count, 0.7)
	if _ground_at >= Engine.get_physics_frames():
		return
	_ground_at = Engine.get_physics_frames() + 7
	if not wet:
		dust(material, at, push * 0.3, 0.42, 1)
	elif _budget > 0:
		_budget -= 1
		var mist := material.dust.lerp(Color(0.42, 0.42, 0.43), 0.65)
		mist.a = 0.30
		_puffs.throw(at, push * 0.4 + _around() * 0.2, mist, randf_range(0.6, 1.0), 0.30)
		_crumbs(material, at, push * 0.6, 2, 0.4)


## A piece landed on something.
func land(
	material: DestructMaterial, at: Vector3, energy: float, speed: float, volume: float
) -> void:
	var size := clampf(pow(volume, 1.0 / 3.0), 0.05, 2.0)
	var loud := clampf(energy / 1500.0, 0.0, 1.0)
	sounds.play(
		material.break_sound if energy > 260.0 else material.hit_sound,
		at,
		0.12 + sqrt(loud) * 1.2,
		clampf(1.35 - size * 0.6, 0.55, 1.3)
	)
	if energy > 60.0:
		dust(
			material,
			at + Vector3.UP * 0.05,
			Vector3.UP * 0.35,
			size * 1.1 + loud,
			1 + int(loud * 4)
		)
		_crumbs(
			material,
			at + Vector3.UP * 0.05,
			Vector3.UP * minf(speed, 5.0) * 0.4,
			int(2 + loud * 10),
			0.9
		)
	if energy > 2500.0 and at.y < 0.6:
		_ring(material, at, clampf(size, 0.5, 1.4))
	if energy > 4000.0:
		shaken.emit(at, clampf(energy / 60000.0, 0.05, 0.6))


## Air pushed out from under a heavy piece carries dust along the ground.
func _ring(material: DestructMaterial, at: Vector3, size: float) -> void:
	if _budget < 4:
		return
	_budget -= 6
	var turn := randf() * TAU
	var color := material.dust.lerp(Color(0.62, 0.52, 0.40), 0.5)
	color.a = 0.42
	for i in 6:
		var way := Vector3(cos(turn + i * TAU / 6.0), 0.12, sin(turn + i * TAU / 6.0))
		var speed := randf_range(2.2, 3.6) * size
		_puffs.throw(at + way * size * 0.4, way * speed, color, randf_range(1.3, 2.2), size * 1.3)


## An overloaded joint starts to creak.
func strain(material: DestructMaterial, at: Vector3, loud: bool) -> void:
	if loud:
		sounds.play(material.strain_sound, at, 0.9, 0.9)
	dust(material, at, Vector3.DOWN * 0.7, 0.35, 1)
	_crumbs(material, at, Vector3.DOWN * 0.5, 3, 0.6)


## Pieces thrown by a blast draw streaks of dust behind them.
func trail_all(delta: float) -> void:
	for n in range(smoking.size() - 1, -1, -1):
		var debris := smoking[n]
		debris.smoking -= delta
		if debris.smoking <= 0.0 or debris.frozen:
			smoking.remove_at(n)
		elif Engine.get_physics_frames() % 3 == n % 3:
			var material := debris.structure.material_of(debris.shards[0])
			trail(debris.now.origin, material.dust, 0.25 + debris.reach * 0.6, debris.smoking)


## A streak of dust or smoke behind something that flies.
func trail(at: Vector3, color: Color, size: float, strength: float) -> void:
	color.a = clampf(strength, 0.0, 0.5)
	_puffs.throw(at, _around() * 0.3, color, randf_range(0.6, 1.1), size)


## Smoke that climbs from a beacon or an exhaust pipe.
func signal_smoke(at: Vector3, color: Color, size := 1.0) -> void:
	var up := Vector3.UP * randf_range(1.2, 2.2) + _around() * 0.35
	_puffs.throw(at, up, color, randf_range(1.4, 2.4), randf_range(0.5, 1.0) * size)


## Burning fuel on top of a blast: a ball of fire that climbs and turns into a black column.
func fireball(at: Vector3, radius: float) -> void:
	var size := radius * 0.5
	var big := radius > BIG_BLAST
	for i in _affordable(14 if big else 6):
		var out := _around() * Vector3(1.0, 0.5, 1.0) * size * 1.6
		var rise := Vector3.UP * randf_range(1.5, 4.5) * sqrt(size)
		_flames.throw(
			at + out * 0.25 + Vector3.UP * size * 0.4,
			out + rise,
			Color(0.16, 0.13, 0.11, 1.98),
			randf_range(1.7, 2.9),
			size * randf_range(1.1, 2.0)
		)
	for i in _affordable(8 if big else 3):
		_puffs.throw(
			at + Vector3.UP * size * randf_range(0.5, 1.8),
			Vector3.UP * randf_range(2.0, 6.0) * sqrt(size) + _around(),
			Color(0.07, 0.065, 0.06, 0.8),
			randf_range(2.6, 4.6),
			size * randf_range(1.2, 2.2)
		)
	for i in _affordable(26 if big else 10):
		var fly := (_around() + Vector3.UP * 0.7) * randf_range(5.0, 12.0) * sqrt(size)
		_chips[&"spark"].throw_along(
			at, fly, Color.WHITE, randf_range(0.6, 1.6), randf_range(0.08, 0.2)
		)


## A leaking tank: a tongue of fire, black smoke over it.
func burn(at: Vector3) -> void:
	var up := Vector3.UP * randf_range(1.5, 3.2) + _around() * 0.6
	_flames.throw(at + _around() * 0.25, up, Color(0.2, 0.18, 0.16, 1.8), 0.6, 0.8)
	_puffs.throw(at + Vector3.UP * 0.5, up, Color(0.1, 0.1, 0.1, 0.45), randf_range(1.2, 2.2), 1.1)
	_chips[&"spark"].throw_along(at, up + _around() * 2.0, Color.WHITE, 0.4, 0.05)


## Fire and smoke at the mouth of a gun; without power it is only compressed air.
func muzzle(at: Vector3, way: Vector3, sound: String, power: float) -> void:
	if power <= 0.0:
		_puff(at, way, sound)
		return
	sounds.play(sound, at, 1.6, 1.0)
	_flash.position = at
	_flash.light_energy = 7.0 * power
	for i in 5:
		var fire := Color(0.3, 0.28, 0.26, 1.7)
		_puffs.throw(
			at + way * 0.1 * i, way * (2.0 + i * 1.6) + _around() * 0.4, fire, 0.55, 0.4 * power
		)
	for i in 5:
		_puffs.throw(
			at + way * 0.15 * i, way * (1.5 + i * 1.2) + _around() * 0.6, SMOKE, 1.5, 0.9 * power
		)
	for i in 10:
		var fly := way * randf_range(4.0, 11.0) + _around() * 1.4
		_chips[&"spark"].throw_along(at, fly, Color.WHITE, randf_range(0.12, 0.35), 0.06)


## A white breath and a few sparks of the wheel.
func _puff(at: Vector3, way: Vector3, sound: String) -> void:
	sounds.play(sound, at, 1.3, 1.0)
	for i in 5:
		var breath := Color(0.86, 0.86, 0.84, 0.30)
		_puffs.throw(
			at + way * 0.12 * i, way * (1.5 + i * 1.5) + _around() * 0.4, breath, 0.6, 0.35
		)
	for i in 6:
		var fly := way * randf_range(3.0, 7.0) + _around() * 1.2
		_chips[&"spark"].throw_along(at, fly, Color.WHITE, randf_range(0.1, 0.25), 0.04)


## A blade jumps off metal: a fan of sparks along its new way.
func ricochet(at: Vector3, way: Vector3) -> void:
	_glow(at, 4.0)
	for i in _affordable(26):
		var fly := (way + _around() * 0.7) * randf_range(3.0, 13.0)
		_chips[&"spark"].throw_along(
			at, fly, Color.WHITE, randf_range(0.2, 0.7), randf_range(0.04, 0.1)
		)


## Black grains run out of a can.
func grains(at: Vector3, way: Vector3) -> void:
	for i in 3:
		var fly := way * randf_range(0.6, 1.0) + _around() * 0.12
		_chips[&"crumb"].throw(at, fly, Color(0.05, 0.05, 0.05, 1), 0.9, randf_range(0.004, 0.009))


## Powder burns here: sparks fly up, white smoke stays, the ground around is lit.
func fuse(at: Vector3, way: Vector3) -> void:
	_glow(at + Vector3.UP * 0.25, randf_range(1.2, 2.6))
	for i in _affordable(4):
		var fly := (Vector3.UP * 0.9 + way * 0.5 + _around() * 0.8) * randf_range(1.2, 4.0)
		_chips[&"spark"].throw_along(
			at, fly, Color.WHITE, randf_range(0.2, 0.55), randf_range(0.03, 0.07)
		)
	_flames.throw(
		at + Vector3.UP * 0.05,
		Vector3.UP * randf_range(0.5, 1.3) + _around() * 0.2,
		Color(0.3, 0.28, 0.26, 1.8),
		randf_range(0.18, 0.32),
		randf_range(0.14, 0.26)
	)
	if randf() < 0.22 * ease + 0.06:
		var up := Vector3.UP * randf_range(0.6, 1.3) + _around() * 0.25
		var pale := Color(0.55, 0.54, 0.53, 0.17)
		_puffs.throw(at + Vector3.UP * 0.1, up, pale, randf_range(0.8, 1.5), randf_range(0.25, 0.5))


## The one lamp of all effects; a weaker light does not put out a stronger one.
func _glow(at: Vector3, energy: float) -> void:
	if _flash.light_energy <= energy:
		_flash.position = at
		_flash.light_energy = energy
		_flash.visible = true


func give_way(material: DestructMaterial, at: Vector3, area: float) -> void:
	var size := clampf(sqrt(area), 0.05, 0.6)
	sounds.play(material.break_sound, at, 0.35 + size, 1.2 - size * 0.5)
	dust(material, at, Vector3.DOWN * 0.3, 0.25 + size, 1)
	_crumbs(material, at, Vector3.DOWN * 0.6, 3 + int(size * 10.0), 0.8)


func come_loose(material: DestructMaterial, at: Vector3, volume: float) -> void:
	if volume > 0.004:
		dust(material, at, Vector3.ZERO, clampf(pow(volume, 1.0 / 3.0) * 1.2, 0.25, 1.4), 1)
	if volume > 0.35 and _rumbled <= 0.0:
		_rumbled = 0.8
		sounds.play(
			"rumble", at, clampf(0.5 + volume * 0.25, 0.5, 1.6), 1.1 - minf(volume * 0.06, 0.4)
		)
		shaken.emit(at, clampf(volume * 0.06, 0.05, 0.35))


## A lump, a post or a trunk cracks into several.
func snap(material: DestructMaterial, at: Vector3, volume: float) -> void:
	var size := clampf(pow(volume, 1.0 / 3.0), 0.1, 1.2)
	_crumbs(material, at, Vector3.UP * 1.5, int(4 + size * 8.0), 0.9 + size * 0.6)
	if material.dust_amount > 0.0:
		dust(material, at, Vector3.UP * 0.3, 0.3 + size, 1)


## A piece too small to simulate turns into chips.
func crumble(material: DestructMaterial, at: Vector3, velocity: Vector3, volume: float) -> void:
	var size := pow(maxf(volume, 1e-7), 1.0 / 3.0)
	_crumbs(material, at, velocity * 0.8, clampi(int(size * 60.0), 3, 14), 1.0 + size * 3.0)
	if material.dust_amount > 0.0:
		dust(material, at, velocity * 0.2, 0.2 + size * 1.5, 1)
	if material.chip == &"glass":
		sounds.play(material.break_sound, at, 0.8, 1.0)


func explosion(at: Vector3, radius: float) -> void:
	var deep := clampf(2.6 / radius, 0.6, 1.0)
	sounds.play("explosion", at, 2.0, randf_range(0.9, 1.05) * deep)
	shaken.emit(at, 1.0)
	_flash.position = at + Vector3.UP * 0.3
	_flash.light_energy = 16.0
	_flash.visible = true
	for i in 11:
		var out := _around() * randf_range(1.0, 5.5)
		_flames.throw(
			at + out * 0.05,
			out,
			Color(0.13, 0.12, 0.11, 1.95),
			randf_range(0.7, 1.5),
			radius * randf_range(0.6, 1.1)
		)
	for i in 9:
		var side := (
			Vector3(randf_range(-1, 1), randf_range(0.0, 0.35), randf_range(-1, 1)).normalized()
		)
		_puffs.throw(
			at,
			side * randf_range(4.0, 10.0),
			Color(0.55, 0.49, 0.41, 0.6),
			randf_range(1.6, 3.4),
			radius * randf_range(0.8, 1.35)
		)
	for i in 46:
		var fly := (_around() + Vector3.UP * 0.4) * randf_range(4.0, 15.0)
		_chips[&"spark"].throw_along(
			at, fly, Color.WHITE, randf_range(0.25, 0.9), randf_range(0.05, 0.14)
		)
	if radius > BIG_BLAST:  # a column of smoke stays over it
		for i in 12:
			var up := Vector3.UP * randf_range(2.0, 9.0) + _around() * 1.2
			_puffs.throw(at, up, SMOKE, randf_range(2.4, 4.2), radius * randf_range(0.5, 0.9))
	if at.y < 1.6:
		_scorch(at, radius * 1.3)


func _crumbs(
	material: DestructMaterial, at: Vector3, push: Vector3, count: int, size: float
) -> void:
	var pool := _chips[material.chip]
	var spread := 0.7 + push.length() * 0.45
	for i in _affordable(count):
		var fly := push * randf_range(0.3, 1.2) + _around() * spread * randf_range(0.3, 1.2)
		if material.chip == &"spark":
			pool.throw_along(
				at, fly * 1.8, Color.WHITE, randf_range(0.15, 0.45), randf_range(0.03, 0.08)
			)
			continue
		var color := material.chip_color
		color.a = 0.0 if material.chip == &"glass" else 1.0
		pool.throw(
			at + _around() * 0.06,
			fly,
			color,
			randf_range(3.0, 9.0),
			size * randf_range(0.012, 0.04)
		)


func dust(material: DestructMaterial, at: Vector3, push: Vector3, size: float, count: int) -> void:
	var amount := material.dust_amount * Tuning.value("dust")
	if amount <= 0.05:
		return
	for i in _affordable(count):
		if _budget <= 0:
			return
		_budget -= 1
		var color := material.dust
		color.a = clampf(0.5 * amount, 0.0, 0.8)
		_puffs.throw(
			at + _around() * size * 0.25,
			push * randf_range(0.5, 1.4) + _around() * 0.5 * (0.5 + size),
			color,
			randf_range(1.2, 2.6) * (0.7 + size * 0.5),
			size * randf_range(0.8, 1.7) * (0.7 + 0.3 * amount)
		)


func _around() -> Vector3:
	return Vector3(randfn(0.0, 0.6), randfn(0.0, 0.6), randfn(0.0, 0.6))


## Less dust and fewer splinters while the phone cannot keep up.
func _affordable(count: int) -> int:
	return ceili(count * lerpf(0.4, 1.0, ease))


func _pool(count: int, shape: Mesh, look: Material, motion: Dictionary) -> ParticlePool:
	var pool := ParticlePool.new(count, shape, look, motion)
	add_child(pool)
	return pool


## An uneven little box.
func _lump(size: Vector3) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	tool.set_smooth_group(-1)
	var corners: Array[Vector3] = []
	for i in 8:
		var side := Vector3(1 if i & 1 else -1, 1 if i & 2 else -1, 1 if i & 4 else -1)
		var skew := 0.65 + 0.35 * fposmod(i * 0.618 + 0.3, 1.0)
		corners.append(side * size * 0.5 * skew)
	for face: Array in [
		[0, 1, 3, 2], [4, 6, 7, 5], [0, 4, 5, 1], [2, 3, 7, 6], [0, 2, 6, 4], [1, 5, 7, 3]
	]:
		for i: int in [0, 1, 2, 0, 2, 3]:
			tool.add_vertex(corners[face[i]])
	tool.generate_normals()
	return tool.commit()


func _flake() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for corner: Vector3 in [Vector3(-0.9, -0.5, 0), Vector3(1.1, -0.2, 0), Vector3(-0.1, 1.0, 0)]:
		tool.set_normal(Vector3.BACK)
		tool.add_vertex(corner)
	return tool.commit()


func _make_scorches() -> void:
	var look := StandardMaterial3D.new()
	look.albedo_texture = load("res://effects/scorch.webp")
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.roughness = 1.0
	look.render_priority = -1
	var plane := PlaneMesh.new()
	plane.material = look
	for i in SCORCHES:
		var mark := MeshInstance3D.new()
		mark.mesh = plane
		mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mark.visible = false
		add_child(mark)
		_scorches.append(mark)


func _scorch(at: Vector3, size: float) -> void:
	var mark := _scorches[_next_scorch]
	_next_scorch = (_next_scorch + 1) % SCORCHES
	var turn := Basis(Vector3.UP, randf() * TAU).scaled(Vector3(size, 1.0, size))
	mark.transform = Transform3D(turn, Vector3(at.x, 0.012 + 0.001 * _next_scorch, at.z))
	mark.visible = true
	mark.reset_physics_interpolation()
