class_name Car extends CharacterBody3D
## Arcade car: heading + planar velocity, grip pulls velocity toward the heading.
## Brake while steering at speed starts a drift (low grip); drifting charges nitro.

signal hit(strength: float)
signal drift_ended(score: float)

const MODEL_SCALE := 1.6
const GRAVITY := 30.0

var track: Track
var stats := {"speed": 1.0, "accel": 1.0, "grip": 1.0, "nitro": 1.0}
var is_player := false
var ai: AIDriver = null
var display_name := ""
var speed_mult := 1.0          # bots: cup difficulty x rubber band
var frozen := true             # before the start lights

# inputs (set by player input or AI every physics frame)
var in_steer := 0.0
var in_gas := 0.0
var in_brake := 0.0
var in_nitro := false

# state
var yaw := 0.0
var vel := Vector3.ZERO
var vf := 0.0
var slip := 0.0
var drifting := false
var drift_time := 0.0
var drift_score := 0.0
var drift_dir := 0.0
var _release_t := 0.0
var _grip_blend := 1.0
var nitro := 0.0
var nitro_active := false
var offroad := false
var steer_vis := 0.0

# track progress
var track_i := -1
var track_d := 0.0
var lateral := 0.0
var lap := 0
var total_progress := 0.0
var finished := false
var finish_time := 0.0
var _stuck_time := 0.0

# visuals
var model: Node3D
var body_node: Node3D
var wheels_front: Array[Node3D] = []
var wheels_all: Array[Node3D] = []
var smoke: Array[CPUParticles3D] = []
var skid_marks: SkidMarks
var _skid_accum := 0.0
var nitro_flame: CPUParticles3D

# sound
var engine_snd: Node
var skid_snd: Node
var impact_snd: Node


func setup(p_track: Track, model_name: String, p_stats: Dictionary, player: bool, p_skids: SkidMarks) -> void:
	track = p_track
	stats = p_stats
	is_player = player
	skid_marks = p_skids
	collision_layer = 2
	collision_mask = 1   # cars are separated softly by the race (bumper-car style)
	floor_snap_length = 0.6
	floor_max_angle = deg_to_rad(50)
	wall_min_slide_angle = deg_to_rad(5)
	var cs := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.8, 0.9, 3.9)
	cs.shape = box
	cs.position = Vector3(0, 0.55, 0)
	add_child(cs)
	model = (load("res://assets/cars/%s.glb" % model_name) as PackedScene).instantiate()
	model.scale = Vector3.ONE * MODEL_SCALE
	add_child(model)
	body_node = model.get_node_or_null("body")
	for n in ["wheel-front-left", "wheel-front-right"]:
		var w := model.get_node_or_null(n)
		if w:
			wheels_front.append(w)
			wheels_all.append(w)
	for n in ["wheel-back-left", "wheel-back-right"]:
		var w := model.get_node_or_null(n)
		if w:
			wheels_all.append(w)
	_make_smoke()
	_make_nitro_flame()
	_make_sounds()


func place_at(xf: Transform3D) -> void:
	global_transform = Transform3D(Basis.IDENTITY, xf.origin)
	var f := xf.basis.z
	yaw = atan2(f.x, f.z)
	rotation.y = yaw
	vel = Vector3.ZERO
	vf = 0.0
	track_i = track.closest_index(global_position, -1)
	track_d = track.progress_of(global_position, track_i)


# ---------------------------------------------------------------- physics

func _physics_process(dt: float) -> void:
	if ai and (not is_player or ai.autopilot):
		ai.update(self, dt)
	else:
		_read_player_input()
	if frozen:
		in_gas = 0.0
		in_brake = 0.0
		in_nitro = false
		vel = Vector3.ZERO
		vf = 0.0
		_update_track()
		return
	_update_track()
	_drive(dt)
	_check_stuck(dt)


func _read_player_input() -> void:
	in_steer = Input.get_axis("steer_left", "steer_right")
	in_gas = Input.get_action_strength("gas")
	in_brake = Input.get_action_strength("brake")
	in_nitro = Input.is_action_pressed("nitro")


func _update_track() -> void:
	var prev_d := track_d
	track_i = track.closest_index(global_position, track_i)
	track_d = track.progress_of(global_position, track_i)
	lateral = track.lateral_of(global_position, track_i)
	offroad = abs(lateral) > track.half + 0.6
	var delta_d := track_d - prev_d
	if delta_d < -track.length * 0.5:
		lap += 1
	elif delta_d > track.length * 0.5:
		lap -= 1
	total_progress = lap * track.length + track_d


func _drive(dt: float) -> void:
	var T: Dictionary = Game.tuning
	var max_speed: float = T.max_speed * stats.speed * speed_mult
	if offroad:
		max_speed *= T.offroad_max_speed
	# --- steering
	steer_vis = move_toward(steer_vis, in_steer, dt * 6.0)
	var speed_abs := absf(vf)
	var low := clampf(speed_abs / 7.0, 0.0, 1.0)
	var high := lerpf(1.0, T.steer_high_speed_factor, clampf(speed_abs / T.max_speed, 0.0, 1.0))
	var rate: float = T.steer_rate * low * high
	if drifting:
		rate *= T.drift_steer_mult
	yaw -= steer_vis * rate * signf(vf if absf(vf) > 0.5 else 1.0) * dt
	var fwd := Vector3(sin(yaw), 0, cos(yaw))
	var right := Vector3(-cos(yaw), 0, sin(yaw))
	vf = vel.dot(fwd)
	var vl := vel.dot(right)
	# --- drift state
	if not drifting and in_brake > 0.5 and absf(in_steer) > 0.3 and vf > T.drift_min_speed:
		drifting = true
		drift_time = 0.0
		drift_score = 0.0
		drift_dir = signf(in_steer)
		_release_t = 0.0
		vl += -drift_dir * vf * 0.12   # kick the tail out
	if drifting:
		drift_time += dt
		# the drift lasts while you steer into it; let go or steer the other way to grip again
		if in_steer * drift_dir < 0.15:
			_release_t += dt
		else:
			_release_t = 0.0
		if vf < 7.0 or (drift_time > 0.25 and _release_t > 0.12):
			end_drift(1.0)
	# --- grip (recovers smoothly after a drift)
	_grip_blend = minf(1.0, _grip_blend + dt * 3.0)
	if drifting:
		# the velocity direction chases the heading, speed is mostly kept:
		# steady drift angle = yaw rate / drift_grip, so a drift turns tighter than grip
		var spd := sqrt(vf * vf + vl * vl)
		var ang := atan2(vl, maxf(vf, 0.1))
		ang -= ang * minf(1.0, float(T.drift_grip) * dt)
		ang = clampf(ang, -1.1, 1.1)
		spd -= (1.0 - float(T.drift_speed_keep)) * spd * absf(ang) * dt
		vf = spd * cos(ang)
		vl = spd * sin(ang)
	else:
		var grip: float = lerpf(T.drift_grip, T.grip * stats.grip, _grip_blend)
		var vl_new := vl * exp(-grip * dt)
		if vf > 0.0:
			vf += (absf(vl) - absf(vl_new)) * 0.35
		vl = vl_new
	slip = atan2(vl, maxf(absf(vf), 0.1))
	# --- nitro
	nitro_active = in_nitro and nitro > 0.01 and vf > 2.0
	if nitro_active:
		nitro = maxf(0.0, nitro - T.nitro_burn * dt)
		max_speed *= T.nitro_speed_bonus
		vf += T.nitro_accel * dt
	if drifting and absf(slip) > 0.12 and vf > 10.0:
		var gain: float = T.nitro_gain * stats.nitro * clampf(absf(slip) / 0.45, 0.3, 1.25) * dt
		nitro = minf(1.0, nitro + gain)
		drift_score += absf(slip) * vf * dt * 10.0
	# --- throttle / brake
	if in_gas > 0.05 and in_brake < 0.5:
		if vf < max_speed:
			var a: float = T.accel * stats.accel * (1.0 - clampf(vf / max_speed, 0.0, 1.0) * 0.8)
			vf = minf(vf + a * in_gas * dt, max_speed)
	elif in_brake > 0.05:
		if drifting:
			vf -= T.brake * 0.08 * dt
		elif vf > 0.5:
			vf = maxf(0.0, vf - T.brake * in_brake * dt)
		elif in_gas < 0.05:
			vf = move_toward(vf, -T.reverse_speed, T.accel * 0.6 * dt)
	else:
		vf = move_toward(vf, 0.0, (2.0 + absf(vf) * T.drag * 0.1) * dt)
	if vf > max_speed:
		vf = move_toward(vf, max_speed, 14.0 * dt)
	vel = fwd * vf + right * vl
	# --- move
	var vy := velocity.y
	if is_on_floor():
		vy = -1.0
	else:
		vy -= GRAVITY * dt
	velocity = Vector3(vel.x, vy, vel.z)
	var before := vel
	move_and_slide()
	rotation = Vector3(0, yaw, 0)
	vel = Vector3(velocity.x, 0, velocity.z)
	_handle_collisions(before)


func _handle_collisions(before: Vector3) -> void:
	for k in get_slide_collision_count():
		var col := get_slide_collision(k)
		var n := col.get_normal()
		if absf(n.y) > 0.6:
			continue
		n.y = 0
		n = n.normalized()
		var strength := -before.dot(n)
		if strength < 1.0:
			continue
		var other := col.get_collider()
		if other is Car:
			var o := other as Car
			o.vel -= n * strength * 0.45
			vel += n * strength * 0.25
		else:
			vel += n * strength * 0.35
			vel *= 0.94
			if drifting and strength > 7.0:
				end_drift(0.5)
		if strength > 3.0:
			hit.emit(strength)
			if impact_snd and not impact_snd.playing:
				impact_snd.volume_db = clampf(remap(strength, 3.0, 20.0, -16.0, 0.0), -16.0, 0.0)
				impact_snd.play()
		break


func end_drift(score_factor: float) -> void:
	if not drifting:
		return
	drifting = false
	_grip_blend = 0.0
	drift_ended.emit(drift_score * score_factor)


func _check_stuck(dt: float) -> void:
	if frozen or finished:
		_stuck_time = 0.0
		return
	var far := absf(lateral) > track.half + 30.0
	if (absf(vf) < 1.5 and in_gas > 0.5) or far:
		_stuck_time += dt
	else:
		_stuck_time = 0.0
	if _stuck_time > (0.5 if far else 2.5):
		respawn()


func respawn() -> void:
	_stuck_time = 0.0
	var tp := total_progress - 4.0
	place_at(track.xform_at(tp, 0.0))
	lap = int(floor(tp / track.length))
	total_progress = lap * track.length + track_d
	drifting = false


# ---------------------------------------------------------------- visuals

func _process(dt: float) -> void:
	var spin := vf * dt / (0.3 * MODEL_SCALE)
	for w in wheels_all:
		w.rotation.x += spin
	for w in wheels_front:
		w.rotation.y = -steer_vis * 0.45
	if body_node:
		var roll := clampf(-vel.dot(Vector3(-cos(yaw), 0, sin(yaw))) * 0.012, -0.12, 0.12)
		body_node.rotation.z = lerpf(body_node.rotation.z, roll + steer_vis * 0.04 * clampf(vf / 20.0, 0.0, 1.0), dt * 8.0)
		var pitch := -0.03 if in_gas > 0.5 and vf < 20.0 else (0.04 if in_brake > 0.5 and vf > 3.0 and not drifting else 0.0)
		body_node.rotation.x = lerpf(body_node.rotation.x, pitch, dt * 6.0)
	var smoking := (drifting and absf(slip) > 0.1) or (in_gas > 0.5 and vf > 0.5 and vf < 6.0 and not frozen)
	for s in smoke:
		s.emitting = smoking
	if nitro_flame:
		nitro_flame.emitting = nitro_active
	if drifting and absf(slip) > 0.1 and skid_marks:
		_skid_accum += absf(vf) * dt
		if _skid_accum > 0.6:
			_skid_accum = 0.0
			var right := Vector3(-cos(yaw), 0, sin(yaw))
			var back := -Vector3(sin(yaw), 0, cos(yaw)) * 1.3
			for side: float in [-0.75, 0.75]:
				skid_marks.add(global_position + back + right * side, yaw)
	_update_sounds(dt)


static var _puff_tex: ImageTexture


static func puff_texture() -> ImageTexture:
	if _puff_tex == null:
		var n := 64
		var img := Image.create(n, n, false, Image.FORMAT_RGBA8)
		for y in n:
			for x in n:
				var d := Vector2(x - n * 0.5 + 0.5, y - n * 0.5 + 0.5).length() / (n * 0.5)
				var a := clampf(1.0 - d, 0.0, 1.0)
				img.set_pixel(x, y, Color(1, 1, 1, a * a * (3.0 - 2.0 * a)))
		img.generate_mipmaps()
		_puff_tex = ImageTexture.create_from_image(img)
	return _puff_tex


static func _ramp(c0: Color, c1: Color) -> Gradient:
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 1.0])
	g.colors = PackedColorArray([c0, c1])
	return g


func _make_smoke() -> void:
	var tex: Texture2D = puff_texture()
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = tex
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	var quad := QuadMesh.new()
	quad.size = Vector2(1.2, 1.2)
	quad.material = mat
	var grad := _ramp(Color(0.95, 0.95, 0.95, 0.6), Color(1, 1, 1, 0.0))
	var curve := Curve.new()
	curve.add_point(Vector2(0, 0.5))
	curve.add_point(Vector2(1, 2.2))
	for side: float in [-0.75, 0.75]:
		var p := CPUParticles3D.new()
		p.mesh = quad
		p.amount = 24 if is_player else 12
		p.lifetime = 1.1
		p.emitting = false
		p.local_coords = false
		p.direction = Vector3(0, 1, -0.4)
		p.spread = 25.0
		p.initial_velocity_min = 1.0
		p.initial_velocity_max = 2.5
		p.gravity = Vector3(0, 0.6, 0)
		p.damping_min = 1.0
		p.damping_max = 2.0
		p.scale_amount_curve = curve
		p.color_ramp = grad
		p.position = Vector3(side, 0.3, -1.35)
		p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(p)
		smoke.append(p)


func _make_nitro_flame() -> void:
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.vertex_color_use_as_albedo = true
	mat.albedo_texture = puff_texture()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.55, 0.55)
	quad.material = mat
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.4, 1.0])
	grad.colors = PackedColorArray([Color(0.6, 0.9, 1.0, 1.0), Color(0.2, 0.5, 1.0, 0.8), Color(1.0, 0.4, 0.1, 0.0)])
	var p := CPUParticles3D.new()
	p.mesh = quad
	p.amount = 30
	p.lifetime = 0.25
	p.emitting = false
	p.local_coords = false
	p.direction = Vector3(0, 0, -1)
	p.spread = 6.0
	p.initial_velocity_min = 6.0
	p.initial_velocity_max = 9.0
	p.gravity = Vector3.ZERO
	p.color_ramp = grad
	p.position = Vector3(0, 0.45, -2.05)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	nitro_flame = p


func _make_sounds() -> void:
	var eng: AudioStreamOggVorbis = (load("res://assets/sfx/engine.ogg") as AudioStreamOggVorbis).duplicate()
	eng.loop = true
	var sk: AudioStreamOggVorbis = (load("res://assets/sfx/skid.ogg") as AudioStreamOggVorbis).duplicate()
	sk.loop = true
	if is_player:
		engine_snd = AudioStreamPlayer.new()
		skid_snd = AudioStreamPlayer.new()
		impact_snd = AudioStreamPlayer.new()
	else:
		engine_snd = AudioStreamPlayer3D.new()
		skid_snd = AudioStreamPlayer3D.new()
		impact_snd = AudioStreamPlayer3D.new()
		for s in [engine_snd, skid_snd, impact_snd]:
			s.unit_size = 6.0
			s.max_distance = 70.0
	engine_snd.stream = eng
	skid_snd.stream = sk
	impact_snd.stream = load("res://assets/sfx/impact.ogg")
	engine_snd.volume_db = -14.0
	skid_snd.volume_db = -80.0
	add_child(engine_snd)
	add_child(skid_snd)
	add_child(impact_snd)
	engine_snd.play()
	skid_snd.play()


func _update_sounds(dt: float) -> void:
	if engine_snd == null:
		return
	var sp := clampf(absf(vf) / 38.0, 0.0, 1.3)
	var target_pitch := 0.6 + sp * 1.9 + (0.25 if in_gas > 0.5 else 0.0) + (0.3 if nitro_active else 0.0)
	engine_snd.pitch_scale = lerpf(engine_snd.pitch_scale, target_pitch, dt * 4.0)
	var base := -9.0 if is_player else -4.0
	engine_snd.volume_db = lerpf(engine_snd.volume_db, base + sp * 4.0, dt * 4.0)
	var skid_target := -80.0
	if drifting and absf(slip) > 0.1:
		skid_target = remap(clampf(absf(slip), 0.1, 0.6), 0.1, 0.6, -14.0, -3.0)
	skid_snd.volume_db = lerpf(skid_snd.volume_db, skid_target, dt * 10.0)
	skid_snd.pitch_scale = clampf(0.8 + absf(vf) / 50.0, 0.8, 1.6)
