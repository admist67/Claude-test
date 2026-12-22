class_name Hud
extends Control
## Speed, gear and the two buttons that are always at hand.

signal menu_asked
signal recover_asked

const FLIPPED_AFTER := 0.8

var vehicle: Vehicle
var keeper: FrameKeeper

var _slowest := INF
var _wait := 0.0
var _settle := 3.0

@onready var _speed: Label = $Speed
@onready var _gear: Label = $Gear
@onready var _fps: Label = $Fps
@onready var _menu: Button = $Top/Menu
@onready var _recover: Button = $Top/Recover
@onready var _flipped: Button = $Flipped


func _ready() -> void:
	theme = UiLook.theme()
	for button: Button in [_menu, _recover, _flipped]:
		button.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_theme_stylebox_override("normal", UiLook.dark())


## Buttons react to any finger: an ordinary button hears only the first one, and that is on the gas.
func _input(event: InputEvent) -> void:
	var tap := event as InputEventScreenTouch
	if tap == null or not tap.pressed or not is_visible_in_tree():
		return
	if _menu.get_global_rect().has_point(tap.position):
		get_viewport().set_input_as_handled()
		menu_asked.emit()
	elif _is_recover(tap.position):
		get_viewport().set_input_as_handled()
		recover_asked.emit()


func _is_recover(at: Vector2) -> bool:
	return (
		_recover.get_global_rect().has_point(at)
		or (_flipped.visible and _flipped.get_global_rect().has_point(at))
	)


## Loading hitches right after a jump across the map do not count.
func settle() -> void:
	_settle = 2.0
	_slowest = INF


func _process(delta: float) -> void:
	_speed.text = str(roundi(absf(vehicle.linear_velocity.length()) * 3.6))
	_gear.text = "R" if vehicle.gear < 0 else str(vehicle.gear)
	_flipped.visible = vehicle.flipped_time > FLIPPED_AFTER
	_fps.visible = Settings.show_fps
	_settle -= delta
	_wait += delta
	if _wait < 0.5:
		return
	_wait = 0.0
	var fps := Engine.get_frames_per_second()
	if _settle <= 0.0:
		_slowest = minf(_slowest, fps)
	var version: String = ProjectSettings.get_setting("application/config/version")
	var least := "…" if is_inf(_slowest) else str(int(_slowest))
	_fps.text = (
		"%s · FPS %d · мин. %s\nГП %.1f мс · ЦП %.1f мс\n%d Гц · картинка %d%%"
		% [
			version,
			fps,
			least,
			keeper.gpu_ms,
			keeper.cpu_ms,
			roundi(maxf(DisplayServer.screen_get_refresh_rate(), 0.0)),
			roundi(keeper.share() * 100.0)
		]
	)
