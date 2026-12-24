class_name Hud
extends CanvasLayer
## What lies on the glass while playing: buttons, hints, how much is gone, counters of the test
## build, and the pages of the pause. Knows the tools only by their icons.

signal acted(action: StringName)
signal stopped(action: StringName)

const TAKE := "take_"
const HINT_TIME := 3.5
const HINT_HEIGHT := 52.0
const HOW_OFTEN := 0.25
const COUNTERS := (
	"FPS %d (мин. %d)\nДвижутся %d · обломков %d\n"
	+ "Расчёт связей %.1f мс\nФизика %.1f мс · видео %.1f мс\nКартинка %d%%"
)

var _was_waiting := false
var _hint_left := 0.0
var _worst_frame := 0.0
var _since := 0.0

@onready var touch: TouchControls = $Touch
@onready var panel: TuningPanel = $Safe/Panel
@onready var speed: SpeedTest = $Safe/SpeedTest
@onready var pages: ScreenStack = $Pages
@onready var _safe: Control = $Safe
@onready var _counters: Label = $Safe/Counters
@onready var _destroyed: DestroyedMeter = $Safe/Destroyed
@onready var _hint: Label = $Safe/Hint
@onready var _curtain: ColorRect = $Curtain


func _ready() -> void:
	pages.closing_action = &"pause"
	_make_buttons()
	_keep_off_the_notch()
	get_viewport().size_changed.connect(_keep_off_the_notch)
	Settings.news.changed.connect(_on_setting)
	for key: String in ["counters", "buttons", "left_handed"]:
		_on_setting(key)


func _exit_tree() -> void:
	Settings.news.changed.disconnect(_on_setting)


func _make_buttons() -> void:
	touch.add_button(&"use", _icon("hammer"), Vector2(180, 215), 82.0)
	touch.add_button(&"jump", _icon("jump"), Vector2(330, 110), 56.0)
	touch.add_button(&"detonate", _icon("blast"), Vector2(355, 270), 62.0)
	# What wipes everything lies farthest from what is touched most.
	touch.add_button(&"pause", _icon("pause"), Vector2(62, 62), 42.0, false)
	touch.add_button(&"reset", _icon("reset"), Vector2(362, 62), 42.0, false)
	touch.add_button(&"slow_motion", _icon("slow"), Vector2(162, 62), 42.0, false)
	touch.add_button(&"tune", _icon("tune"), Vector2(262, 62), 42.0, false)
	show_charges(0)
	touch.covered.append(panel)
	touch.pressed.connect(acted.emit)
	touch.released.connect(stopped.emit)


static func _icon(key: String) -> Texture2D:
	return load("res://ui/icons/%s.svg" % key)


## One button for every tool that is there.
func show_tools(tools: Array[PlayerTool]) -> void:
	var actions: Array[StringName] = []
	var icons: Array[Texture2D] = []
	for i in tools.size():
		actions.append(TAKE + str(i))
		icons.append(tools[i].icon)
	touch.add_strip(actions, icons)


func show_tool(tool: PlayerTool, index: int) -> void:
	touch.change_button(&"use", {"icon": tool.icon})
	_hint.text = tool.hint
	# The strip is not always in the middle of the screen, and the words must not cover a button.
	var top := touch.global_position + touch.strip_top() - _safe.global_position
	_hint.offset_left = top.x - _safe.size.x * 0.5
	_hint.offset_right = _hint.offset_left
	_hint.offset_bottom = top.y - _safe.size.y - 18.0
	_hint.offset_top = _hint.offset_bottom - HINT_HEIGHT
	_hint_left = HINT_TIME if _hint.text else 0.0
	touch.light_strip(index)


func show_charges(count: int) -> void:
	touch.change_button(&"detonate", {"shown": count > 0, "note": str(count), "lit": true})


func light(action: StringName, on: bool) -> void:
	touch.change_button(action, {"lit": on})


## Everything for playing is there, or gone while something else has the glass.
func show_controls(on: bool) -> void:
	touch.let_go()
	touch.visible = on
	_safe.visible = on


## Closes the view for good: somebody else opens it again.
func draw_curtain() -> void:
	_curtain.mouse_filter = Control.MOUSE_FILTER_STOP
	var motion := Look.motion(_curtain)
	motion.tween_property(_curtain, "color:a", 1.0, Look.FAST)
	await motion.finished


## Once per frame while playing; `real` is not slowed down.
func follow(game: Game, real: float) -> void:
	_hint_left = maxf(_hint_left - real, 0.0)
	_hint.modulate.a = minf(_hint_left / 0.4, 1.0)
	_hint.visible = _hint_left > 0.0
	var wait := game.player.tool().waiting()
	if wait > 0.0 or _was_waiting:
		touch.change_button(&"use", {"wait": wait})
	_was_waiting = wait > 0.0
	_worst_frame = maxf(_worst_frame, real)
	_since += real
	if _since < HOW_OFTEN:
		return
	_destroyed.share = snappedf(game.demolition.destroyed(), 0.001)
	if _counters.visible:
		_count(game)
	_since = 0.0
	_worst_frame = 0.0


func _count(game: Game) -> void:
	_counters.text = (
		COUNTERS
		% [
			Engine.get_frames_per_second(),
			roundi(1.0 / _worst_frame),
			game.demolition.moving_count(),
			game.demolition.debris_count(),
			game.demolition.solve_ms,
			Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS) * 1000.0,
			game.picture_ms(),
			roundi(get_viewport().scaling_3d_scale * 100.0),
		]
	)


func _on_setting(key: String) -> void:
	match key:
		"counters":
			_counters.visible = Settings.value(key)
		"buttons":
			touch.bigger = Settings.value(key)
		"left_handed":
			touch.mirrored = Settings.value(key)


func _keep_off_the_notch() -> void:
	var side := Look.side_of(get_viewport())
	for control: Control in [touch, _safe]:
		control.offset_left = side
		control.offset_right = -side
