extends Node3D
## The game: one vehicle in the desert. Puts the parts together and passes signals between them.

const TINT_STEP := 0.02
const FELL_BELOW := 4.0
const SHADOW_SIZES: Array[int] = [512, 768, 1024]

@export var paints: Array[Paint] = []
@export var start_place := 0

var _tint := Color.BLACK

@onready var _desert: Desert = $Desert
@onready var _vehicle: Vehicle = $Buggy
@onready var _model: VehicleView = $Buggy/Model
@onready var _shadow: VehicleShadow = $Buggy/Shadow
@onready var _keeper: FrameKeeper = $FrameKeeper
@onready var _rig: CameraRig = $Camera
@onready var _chase: ChaseView = $Camera/Chase
@onready var _tracks: TyreTracks = $Tracks
@onready var _pilot: Pilot = $Pilot
@onready var _touch: TouchControls = $Screen/Touch
@onready var _hud: Hud = $Screen/Hud
@onready var _menu: Menu = $Screen/Menu


func _ready() -> void:
	# After the camera has moved: the ground follows the eye of this frame.
	process_priority = 10
	var ground := _desert.ground
	_vehicle.tuning = _vehicle.tuning.duplicate()
	ground.loose = ground.loose.duplicate()
	ground.hard = ground.hard.duplicate()
	_vehicle.ground = ground
	_chase.ground = ground
	_pilot.vehicle = _vehicle
	_pilot.touch = _touch
	_hud.vehicle = _vehicle
	_hud.keeper = _keeper
	_shadow.sun = _desert.sun_direction
	_desert.receive_shadow(_shadow.get_texture())
	_tracks.receive_shadow(_shadow.get_texture())
	_model.look.put("vehicle_map", _shadow.sharp_texture())
	_model.look.put("shade_map", ground.shade_map)
	_menu.setup(_desert.views, paints)
	_menu.tuning.tuned.connect(_vehicle.apply_tuning)
	_menu.tuning.setup("buggy", _vehicle.tuning, ground.loose, ground.hard)
	_menu.closed.connect(_pause.bind(false))
	_menu.place_chosen.connect(_go_to)
	_hud.menu_asked.connect(_pause.bind(true))
	_hud.recover_asked.connect(_recover)
	_touch.looked.connect(_rig.turn)
	_vehicle.bumped.connect(_on_bumped)
	Settings.changed.connect(_apply_settings)
	_apply_settings()
	_go_to(start_place)


func _process(delta: float) -> void:
	var eye := _rig.global_position
	_desert.focus(eye)
	var stick := Input.get_vector(&"look_left", &"look_right", &"look_up", &"look_down")
	if stick != Vector2.ZERO:
		_rig.turn(stick * delta * 2.6)
	var here := _vehicle.global_position
	var tone := _desert.ground.color(here.x, here.z)
	var change := absf(tone.r - _tint.r) + absf(tone.g - _tint.g) + absf(tone.b - _tint.b)
	if change > TINT_STEP:
		_tint = tone
		_model.look.put("dust_color", tone)


func _physics_process(_delta: float) -> void:
	var at := _vehicle.global_position
	_desert.support(at)
	_tracks.follow(_vehicle)
	if at.y < _desert.ground.height(at.x, at.z) - FELL_BELOW:
		_recover()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"pause"):
		_pause(true)
	elif event.is_action_pressed(&"recover"):
		_recover()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		_pause(not get_tree().paused)
	elif what == NOTIFICATION_APPLICATION_PAUSED and is_node_ready():
		_pause(true)


func _pause(is_paused: bool) -> void:
	_touch.release()
	_menu.visible = is_paused
	_hud.visible = not is_paused
	_touch.visible = not is_paused
	get_tree().paused = is_paused


func _go_to(index: int) -> void:
	var place: Dictionary = _desert.views[index]
	var x := float(place["at"][0])
	var z := float(place["at"][1])
	_put(Vector3(x, -INF, z), deg_to_rad(float(place["heading"])))
	_tracks.clear()
	_pause(false)


func _recover() -> void:
	var nose := -_vehicle.global_basis.z
	if Vector2(nose.x, nose.z).length() < 0.2:
		nose = -_rig.global_basis.z
	_put(_vehicle.global_position, atan2(nose.x, -nose.z))


func _put(at: Vector3, heading: float) -> void:
	_vehicle.place(at, heading)
	_desert.support(_vehicle.global_position)
	_rig.show_target(_vehicle, _chase, true)
	_hud.settle()


func _apply_settings() -> void:
	_desert.apply_quality(Settings.quality as Desert.Quality)
	_keeper.reset()
	_shadow.set_detail(SHADOW_SIZES[Settings.quality])
	WheelDust.density = [0.4, 0.7, 1.0][Settings.quality]
	AudioServer.set_bus_volume_linear(0, Settings.volume)
	_model.look.dress(paints[Settings.paint])


func _on_bumped(strength: float) -> void:
	if Settings.vibration and strength > 2.5:
		Input.vibrate_handheld(
			int(clampf(strength * 9.0, 20.0, 90.0)), clampf(strength / 9.0, 0.2, 1.0)
		)
