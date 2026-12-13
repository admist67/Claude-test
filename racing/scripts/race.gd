extends Node3D
## One race: player + 5 bots, countdown, 3 laps, positions, results.
## Command-line (after --): --bot (player on autopilot), --shots=<dir> (save frames and quit).

const LAPS := 3
const BOTS := 5

var track: Track
var skids: SkidMarks
var cars: Array[Car] = []
var player: Car
var cam: ChaseCam
var hud: Hud
var sun: DirectionalLight3D
var env: Environment

var race_time := 0.0
var started := false
var _countdown := 3.6
var _last_count := 4
var _lap_start := 0.0
var best_lap := 0.0
var _player_lap := -1
var finish_order: Array[Car] = []
var _results_shown := false
var _finish_timer := -1.0

# capture mode
var _shots_dir := ""
var _shot_t := 0.0
var _shot_n := 0
var _autopilot := false
var _topdown := false
var _touchtest := false
var _shot_every := 2.5
var _shot_count := 12


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a == "--bot":
			_autopilot = true
		elif a == "--touchtest":
			_touchtest = true
		elif a == "--topdown":
			_topdown = true
		elif a.begins_with("--shots="):
			_shots_dir = a.substr(8)
			_autopilot = true
		elif a.begins_with("--every="):
			_shot_every = float(a.substr(8))
		elif a.begins_with("--count="):
			_shot_count = int(a.substr(8))
	_build_world()
	track = Track.new()
	add_child(track)
	track.build()
	skids = SkidMarks.new()
	add_child(skids)
	_spawn_cars()
	cam = ChaseCam.new()
	cam.far = 900.0
	cam.target = player
	add_child(cam)
	cam.current = true
	cam.snap()
	hud = Hud.new()
	hud.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(hud)
	hud.restart_pressed.connect(func(): get_tree().reload_current_scene())
	if _touchtest:
		_autopilot = false
		player.ai = null
	elif _autopilot:
		hud.touch.visible = false
	if _topdown:
		var top := Camera3D.new()
		top.projection = Camera3D.PROJECTION_ORTHOGONAL
		top.size = 640.0
		top.far = 2000.0
		add_child(top)
		top.global_position = Vector3(0, 600, 140)
		top.rotation_degrees = Vector3(-90, 0, 0)
		top.current = true
		hud.visible = false
		env.fog_enabled = false


func _build_world() -> void:
	var we := WorldEnvironment.new()
	env = Environment.new()
	var sky := Sky.new()
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = Color(0.18, 0.38, 0.78)
	sm.sky_horizon_color = Color(0.62, 0.74, 0.88)
	sm.ground_horizon_color = Color(0.55, 0.62, 0.55)
	sm.ground_bottom_color = Color(0.25, 0.32, 0.22)
	sm.sun_angle_max = 20.0
	sky.sky_material = sm
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.85, 0.84, 0.8)
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.7, 0.8, 0.9)
	env.fog_density = 0.0007
	env.fog_sky_affect = 0.0
	we.environment = env
	add_child(we)
	sun = DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48, -35, 0)
	sun.light_energy = 1.35
	sun.light_color = Color(1.0, 0.97, 0.9)
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 70.0
	add_child(sun)


func _spawn_cars() -> void:
	var holder := Node3D.new()
	holder.name = "Cars"
	add_child(holder)
	var models: Array = Game.bot_models.duplicate()
	var rng := RandomNumberGenerator.new()
	rng.seed = Time.get_ticks_usec()
	models.shuffle()
	var names := ["Макс", "Лена", "Тимур", "Ника", "Борис"]
	# grid: the player starts at the back-middle, bots ahead
	var slots := []
	for k in BOTS + 1:
		slots.append(track.xform_at(-12.0 - k * 7.0, -3.2 if k % 2 == 0 else 3.2))
	var player_slot := BOTS
	for k in BOTS + 1:
		var car := Car.new()
		holder.add_child(car)
		if k == player_slot:
			var cd: Dictionary = Game.car_by_id("hatchback")
			car.setup(track, cd.model, {"speed": cd.speed, "accel": cd.accel, "grip": cd.grip, "nitro": cd.nitro}, true, skids)
			car.display_name = "Ты"
			player = car
			if _autopilot:
				car.ai = AIDriver.new(1.05, true, true, 99)
				car.ai.autopilot = true
			car.drift_ended.connect(_on_drift_ended)
			car.hit.connect(func(s): cam.shake(clampf(s / 10.0, 0.2, 1.0)))
		else:
			var skill := 0.86 + k * 0.03
			car.setup(track, models[k % models.size()], {"speed": 1.0, "accel": 0.95, "grip": 1.0, "nitro": 1.0}, false, skids)
			car.ai = AIDriver.new(skill, false, false, k + 1)
			car.speed_mult = 0.88 + k * 0.02
			car.display_name = names[k]
		car.place_at(slots[k])
		if car.track_d > track.length * 0.5:
			car.lap = -1
		car.total_progress = car.lap * track.length + car.track_d
		cars.append(car)


func _physics_process(dt: float) -> void:
	if not started:
		_countdown -= dt
		var c := int(ceil(_countdown))
		if c != _last_count and c <= 3 and c >= 1:
			_last_count = c
			hud.flash(str(c), Color(1.0, 0.85, 0.3), 0.7)
		if _countdown <= 0.0:
			started = true
			hud.flash("СТАРТ!", Color(0.4, 1.0, 0.5), 0.8)
			for car in cars:
				car.frozen = false
		_update_hud()
		return
	race_time += dt
	if _touchtest:
		_fake_touch()
	_separate_cars()
	_rubber_band()
	_check_laps()
	_update_hud()
	if _finish_timer >= 0.0:
		_finish_timer -= dt
		if _finish_timer < 0.0:
			_show_results()


## Cars are two circles each (front and rear). Overlaps are pushed apart and the
## velocities along the contact normal are shared, so a bump never stops a car dead.
func _separate_cars() -> void:
	for a in cars.size():
		for b in range(a + 1, cars.size()):
			var c1 := cars[a]
			var c2 := cars[b]
			if c1.global_position.distance_squared_to(c2.global_position) > 36.0:
				continue
			var f1 := Vector3(sin(c1.yaw), 0, cos(c1.yaw))
			var f2 := Vector3(sin(c2.yaw), 0, cos(c2.yaw))
			var best_pen := 0.0
			var best_n := Vector3.ZERO
			for o1 in [-1.1, 1.1]:
				for o2 in [-1.1, 1.1]:
					var p1: Vector3 = c1.global_position + f1 * o1
					var p2: Vector3 = c2.global_position + f2 * o2
					var d := p2 - p1
					d.y = 0.0
					var pen := 1.9 - d.length()
					if pen > best_pen:
						best_pen = pen
						best_n = d.normalized() if d.length() > 0.01 else f1
			if best_pen <= 0.0:
				continue
			c1.global_position -= best_n * best_pen * 0.5
			c2.global_position += best_n * best_pen * 0.5
			var rel := (c2.vel - c1.vel).dot(best_n)
			if rel < 0.0:
				var imp := -rel * 0.6
				c1.vel -= best_n * imp * 0.5
				c2.vel += best_n * imp * 0.5
				if absf(rel) > 3.0:
					for c in [c1, c2]:
						if c.impact_snd and not c.impact_snd.playing:
							c.impact_snd.volume_db = clampf(remap(absf(rel), 3.0, 15.0, -18.0, -2.0), -18.0, -2.0)
							c.impact_snd.play()
					if c1 == player or c2 == player:
						cam.shake(clampf(absf(rel) / 12.0, 0.15, 0.8))
				if c1.drifting and absf(rel) > 8.0:
					c1.end_drift(0.5)
				if c2.drifting and absf(rel) > 8.0:
					c2.end_drift(0.5)


## --touchtest: presses GAS and then ▶ with fake finger events, like a phone would.
func _fake_touch() -> void:
	var gas_c: Vector2 = hud.touch._buttons[2].c
	var right_c: Vector2 = hud.touch._buttons[1].c
	if race_time < 0.02:
		_touch_event(0, gas_c, true)
	if race_time > 3.0 and race_time < 3.02:
		_touch_event(1, right_c, true)
	if race_time > 4.0 and race_time < 4.02:
		_touch_event(1, right_c, false)


func _touch_event(index: int, pos: Vector2, pressed: bool) -> void:
	var e := InputEventScreenTouch.new()
	e.index = index
	e.position = get_viewport().get_screen_transform() * pos
	e.pressed = pressed
	Input.parse_input_event(e)


func _rubber_band() -> void:
	for car in cars:
		if car == player or car.finished:
			continue
		var gap := player.total_progress - car.total_progress   # + = bot is behind
		var base := 0.88 + cars.find(car) * 0.02
		car.speed_mult = base * (1.0 + clampf(gap / 160.0, -0.05, 0.07))


func _check_laps() -> void:
	for car in cars:
		if car.finished:
			continue
		if car.lap >= LAPS:
			car.finished = true
			car.finish_time = race_time
			finish_order.append(car)
			if car == player:
				_on_player_finish()
	if player.lap != _player_lap and player.lap >= 0:
		if player.lap > _player_lap and _player_lap >= 0:
			var lt := race_time - _lap_start
			if best_lap == 0.0 or lt < best_lap:
				best_lap = lt
			if player.lap == LAPS - 1:
				hud.flash("ПОСЛЕДНИЙ КРУГ", Color(1.0, 0.6, 0.3), 1.2)
			elif player.lap < LAPS:
				hud.flash("КРУГ %d" % (player.lap + 1), Color.WHITE, 0.9)
		_player_lap = player.lap
		_lap_start = race_time


func _on_player_finish() -> void:
	var place := finish_order.find(player) + 1
	hud.flash("ФИНИШ!" if place > 1 else "ПОБЕДА!", Color(1.0, 0.85, 0.3), 1.5)
	player.ai = AIDriver.new(1.0, false, false, 7)
	player.ai.autopilot = true
	_finish_timer = 1.8


func _show_results() -> void:
	if _results_shown:
		return
	_results_shown = true
	var order := cars.duplicate()
	order.sort_custom(func(a, b):
		if a.finished and b.finished:
			return a.finish_time < b.finish_time
		if a.finished != b.finished:
			return a.finished
		return a.total_progress > b.total_progress
	)
	var rows := []
	for k in order.size():
		var c: Car = order[k]
		var t := "--:--"
		if c.finished:
			t = Hud.fmt_time(c.finish_time)
		else:
			var left := LAPS * track.length - c.total_progress
			t = Hud.fmt_time(race_time + left / maxf(c.vf, 15.0))
		rows.append({"place": k + 1, "name": c.display_name, "time": t, "player": c == player})
	hud.show_results(rows, order.find(player) + 1, best_lap)


func player_place() -> int:
	var p := 1
	for car in cars:
		if car == player:
			continue
		if car.finished and (not player.finished or car.finish_time < player.finish_time):
			p += 1
		elif not car.finished and not player.finished and car.total_progress > player.total_progress:
			p += 1
	return p


func _update_hud() -> void:
	hud.set_info(player_place(), cars.size(), player.lap + 1, LAPS, race_time, best_lap)
	hud.set_speed(absf(player.vf) * 3.6, player.nitro, player.nitro_active)
	if player.drifting and player.drift_score > 5.0:
		hud.drift_popup(player.drift_score)


func _on_drift_ended(score: float) -> void:
	if score > 15.0:
		hud.drift_popup(score, true)


func _process(dt: float) -> void:
	if _shots_dir == "":
		return
	_shot_t += dt
	if _shot_t >= _shot_every:
		_shot_t = 0.0
		_shot_n += 1
		var img := get_viewport().get_texture().get_image()
		DirAccess.make_dir_recursive_absolute(_shots_dir)
		img.save_png("%s/shot_%02d.png" % [_shots_dir, _shot_n])
		print("shot ", _shot_n, " t=", snappedf(race_time, 0.1), " place=", player_place(), " lap=", player.lap, " v=", snappedf(player.vf * 3.6, 1), " drift=", player.drifting, " nitro=", snappedf(player.nitro, 0.01))
		if _shot_n >= _shot_count:
			get_tree().quit()
