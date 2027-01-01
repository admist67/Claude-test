class_name Player
extends CharacterBody3D
## First person: walks, runs, jumps, steps over rubble and carries tools.

const WALK := 3.4
const RUN := 6.0
const JUMP := 4.6
const GRIP := 12.0
const AIR_GRIP := 2.5
const STEP := 0.42
const EYES := 1.64
const LOOK_SPEED := 0.0042
const STICK_TURN := 2.6
const STEP_LENGTH := 1.55

## -1 … 1 on both axes, x to the right and y back. Its length past 0.9 means running.
var wish := Vector2.ZERO
var tools: Array[PlayerTool] = []
var tool_index := 0
## What draws the player up instead of the legs, or nothing. Whoever ties it unties it, too, and so
## does a jump.
var rope: Ascent
## The machine one sits in, or nothing. It carries the player and stands for the tool in the hand.
var ride: DiggerSeat

var _yaw := 0.0
var _pitch := 0.0
var _walked := 0.0
## Part of the step, 0 … 1; moves every frame.
var _stride := 0.0
var _shake := 0.0
var _shake_time := 0.0
var _dip := 0.0
var _recoil := 0.0
var _was_falling := 0.0
var _home := Transform3D.IDENTITY
var _borders := Rect2()

@onready var _head: Node3D = $Head
@onready var _camera: Camera3D = $Head/Camera


## Tells where the game starts and how far one may go.
func settle(start: Transform3D, borders: Rect2) -> void:
	_home = start
	_borders = borders
	go_home()


## Gives the player what the map has to break and the tools to do it. Called again with another
## choice it keeps the tools that stay, with all they have left on the map.
func equip(demolition: Worksite, scenes: Array[PackedScene]) -> void:
	if not demolition.fx.shaken.is_connected(_on_shaken):
		demolition.fx.shaken.connect(_on_shaken)
	var in_hand: PlayerTool = tools[tool_index] if tools else null
	var had: Dictionary[String, PlayerTool] = {}
	for item in tools:
		item.put_away()
		had[item.scene_file_path] = item
	tools.clear()
	for scene in scenes:
		var item: PlayerTool = had.get(scene.resource_path)
		had.erase(scene.resource_path)
		if item == null:
			item = scene.instantiate()
			item.player = self
			item.demolition = demolition
			_camera.add_child(item)
			item.visible = false
			item.fit(&"")
		tools.append(item)
	for item: PlayerTool in had.values():
		item.clear()
		item.queue_free()
	tool_index = 0
	take(maxi(tools.find(in_hand), 0))


func tool() -> PlayerTool:
	return ride if ride else tools[tool_index]


func take(index: int) -> void:
	tools[tool_index].put_away()
	tool_index = posmod(index, tools.size())
	if ride == null:
		tools[tool_index].take_out()


## Gets into a machine: the hands are empty then, and nothing touches the player.
func get_in(seat: DiggerSeat) -> void:
	tool().put_away()
	rope = null
	seat.board(self)
	_touch_nothing(true)


## Out of it again, standing here.
func stand_beside(at: Vector3, heading: float) -> void:
	stand_at(Transform3D(Basis(Vector3.UP, heading), at))


func _touch_nothing(on: bool) -> void:
	collision_layer = 0 if on else Demolition.PLAYER_LAYER
	collision_mask = (0 if on else Demolition.GROUND_LAYER | Structure.LAYER | Demolition.BIG_LAYER)


func look(moved: Vector2) -> void:
	var speed: float = LOOK_SPEED * Settings.value("look")
	var up := -1.0 if Settings.value("look_flipped") else 1.0
	_yaw = wrapf(_yaw - moved.x * speed, -PI, PI)
	_pitch = clampf(_pitch - moved.y * speed * up, -1.5, 1.5)


func turn(angle: float) -> void:
	_yaw = wrapf(_yaw + angle, -PI, PI)


func jump() -> void:
	if ride:
		ride.leave()
	elif rope:
		rope = null
		velocity.y = maxf(velocity.y, 0.0) + JUMP * 0.5
	elif is_on_floor():
		velocity.y = JUMP


func go_home() -> void:
	stand_at(_home)


func stand_at(place: Transform3D) -> void:
	if ride:
		ride.let_go()
		_touch_nothing(false)
		tool().take_out()
	rope = null
	# As a fixed body: a moving one would hit whatever it touches with the speed of the whole jump.
	PhysicsServer3D.body_set_mode(get_rid(), PhysicsServer3D.BODY_MODE_STATIC)
	global_transform = Transform3D(Basis.IDENTITY, place.origin)
	force_update_transform()
	PhysicsServer3D.body_set_mode(get_rid(), PhysicsServer3D.BODY_MODE_KINEMATIC)
	velocity = Vector3.ZERO
	_yaw = place.basis.get_euler().y
	_pitch = 0.0
	reset_physics_interpolation()


func eyes() -> Transform3D:
	return Transform3D(_facing(), global_position + Vector3.UP * EYES)


func _facing() -> Basis:
	return Basis.from_euler(Vector3(_pitch, _yaw, 0))


## What is in front of the eyes. Small debris and thin things get a little help with aiming.
func aim(reach: float) -> Dictionary:
	var from := eyes()
	var space := get_world_3d().direct_space_state
	for offset: Vector2 in [
		Vector2.ZERO, Vector2(0, -0.09), Vector2(-0.08, 0), Vector2(0.08, 0), Vector2(0, 0.09)
	]:
		var way := (-from.basis.z + from.basis.x * offset.x + from.basis.y * offset.y).normalized()
		var query := PhysicsRayQueryParameters3D.create(from.origin, from.origin + way * reach)
		query.collision_mask = 1 | Structure.LAYER | Demolition.BIG_LAYER | Demolition.SMALL_LAYER
		var hit := space.intersect_ray(query)
		if hit and (hit.collider == null or offset == Vector2.ZERO):
			hit.way = way
			return hit
	return {}


func kick(power: float) -> void:
	_shake = maxf(_shake, power)


## A shot throws the view up and pushes the body back.
func recoil(power: float) -> void:
	_recoil = power
	kick(power * 6.0)
	velocity -= Basis(Vector3.UP, _yaw) * Vector3.FORWARD * power * 14.0
	Settings.buzz(int(50 + power * 300.0), 1.0)


func _on_shaken(at: Vector3, power: float) -> void:
	var near := 1.0 / (1.0 + global_position.distance_squared_to(at) * 0.02)
	_shake = clampf(_shake + power * near, 0.0, 1.2)
	if power * near > 0.12:
		Settings.buzz(int(40 + 160 * power * near), clampf(power * near * 1.2, 0.1, 1.0))


func _physics_process(delta: float) -> void:
	var stick := Input.get_vector("walk_left", "walk_right", "walk_forward", "walk_back")
	var turn := Input.get_vector("look_left", "look_right", "look_up", "look_down")
	if turn:
		look(turn * turn.length() * STICK_TURN * delta / LOOK_SPEED)
	if Input.is_action_just_pressed("jump"):
		jump()
	if ride:
		ride.drive(wish if wish else stick, _facing(), delta)
	if ride:
		global_position = ride.cab()
		velocity = Vector3.ZERO
		return
	if rope:
		if rope.draw(self, delta) == Ascent.STANDS:
			rope = null
		_was_falling = 0.0
	else:
		_walk(delta, stick)
	if _borders.has_area():
		global_position.x = clampf(global_position.x, _borders.position.x, _borders.end.x)
		global_position.z = clampf(global_position.z, _borders.position.y, _borders.end.y)
	if global_position.y < -5.0:
		go_home()
	_walk_sounds(delta)


func _walk(delta: float, stick: Vector2) -> void:
	var push := wish if wish else stick
	var speed := RUN if push.length() > 0.9 else WALK * minf(push.length() / 0.75, 1.0)
	var way := Basis(Vector3.UP, _yaw) * Vector3(push.x, 0, push.y).normalized() * speed
	var grip := GRIP if is_on_floor() else AIR_GRIP
	velocity.x = lerpf(velocity.x, way.x, 1.0 - exp(-grip * delta))
	velocity.z = lerpf(velocity.z, way.z, 1.0 - exp(-grip * delta))
	if not is_on_floor():
		velocity.y -= 12.0 * delta
		_was_falling = velocity.y
	elif _was_falling < -3.0:
		_dip = clampf(-_was_falling * 0.02, 0.0, 0.22)
		_was_falling = 0.0
	_step_over(delta)
	move_and_slide()


## Lifts the feet over bricks and boards that would stop them.
func _step_over(delta: float) -> void:
	var move := Vector3(velocity.x, 0, velocity.z) * delta
	if not is_on_floor() or move.length_squared() < 1e-6 or not test_move(global_transform, move):
		return
	var ahead := move.normalized() * maxf(move.length(), 0.09)
	var above := global_transform.translated(Vector3.UP * STEP)
	if test_move(global_transform, Vector3.UP * STEP) or test_move(above, ahead):
		return
	var down := KinematicCollision3D.new()
	if test_move(above.translated(ahead), Vector3.DOWN * STEP, down):
		var lift := STEP + down.get_travel().y
		if lift > 0.01 and down.get_normal().y > 0.55:
			global_position += Vector3.UP * lift
			_dip = clampf(_dip + lift * 0.6, 0.0, 0.3)


func _walk_sounds(delta: float) -> void:
	if not is_on_floor():
		return
	var pace := Vector2(velocity.x, velocity.z).length()
	_walked += pace * delta
	if _walked > STEP_LENGTH * (1.25 if pace > WALK else 1.0):
		_walked = 0.0
		if tools:
			tool().demolition.fx.sounds.play("step", global_position, 0.3 + pace * 0.05)


func _process(delta: float) -> void:
	_shake = move_toward(_shake, 0.0, delta * (0.6 + _shake * 2.2))
	_dip = lerpf(_dip, 0.0, 1.0 - exp(-9.0 * delta))
	_recoil = lerpf(_recoil, 0.0, 1.0 - exp(-7.0 * delta))
	_shake_time += delta * 34.0
	var power := _shake * _shake * Tuning.value("shake")
	var at := get_global_transform_interpolated().origin + Vector3.UP * (EYES - _dip)
	var pace := Vector2(velocity.x, velocity.z).length() if rope == null else 0.0
	_stride = fposmod(_stride + pace / STEP_LENGTH * delta, 1.0)
	at.y += sin(_stride * PI) * 0.028 * minf(pace / WALK, 1.4)
	var wobble := Vector3(
		sin(_shake_time), sin(_shake_time * 1.31 + 1.0), sin(_shake_time * 0.77 + 2.0)
	)
	if ride:
		at = ride.view(_facing(), delta)
		power *= 0.5
	_head.global_position = at + wobble * power * 0.03
	_head.rotation = Vector3(_pitch + _recoil, _yaw, 0) + wobble * power * 0.055
