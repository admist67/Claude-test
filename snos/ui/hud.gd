class_name Hud
extends CanvasLayer
## What lies on the glass while playing: buttons, hints, how much is gone, counters of the test
## build, and the pages of the pause. Knows the tools only by their icons.

signal acted(action: StringName)
signal stopped(action: StringName)

const TAKE := "take_"
## Beside the button of the tool: as it was made, and its modifications.
const MODE := "mode_"
const MODES := 3
const MODE_AT := Vector2(90, 372)
const MODE_STEP := 90.0
const MODE_RADIUS := 40.0
const HINT_TIME := 3.5
## The wide button under the small plates: its corner from the right top, and its size.
const WIDE_AT := Vector2(20, 120)
const WIDE := Vector2(384, 84)
const HINT_HEIGHT := 52.0
## One row under the other wide one: both may be there at once.
const BOARD_AT := Vector2(20, 216)
const NEWS_TIME := 7.0
const PARKED := "Экскаватор рядом: подойдите к нему и садитесь"
const HIRED := "У полигона стоит прокатный экскаватор: садитесь"
const HOW_OFTEN := 0.25
const COUNTERS := (
	"FPS %d (мин. %d)\nДвижутся %d · обломков %d\n"
	+ "Расчёт связей %.1f мс\nФизика %.1f мс · видео %.1f мс\nКартинка %d%%"
)

var _was_waiting := false
var _can_board := false
var _ride: DiggerSeat
var _hint_left := 0.0
## Stays in the place of the hints until something else is said, see say().
var _lesson := ""
var _worst_frame := 0.0
var _since := 0.0

@onready var touch: TouchControls = $Touch
@onready var panel: TuningPanel = $Safe/Panel
@onready var speed: SpeedTest = $Safe/SpeedTest
@onready var order: OrderHud = $Safe/Order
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
	for i in MODES:
		var at := MODE_AT + Vector2((MODES - 1 - i) * MODE_STEP, 0)
		touch.add_button(MODE + str(i), _icon("hammer"), at, MODE_RADIUS)
		touch.change_button(MODE + str(i), {"square": true, "shown": false})
	touch.add_plate(&"hand_in", "СДАТЬ РАБОТУ", _icon("check"), WIDE_AT, WIDE)
	touch.add_plate(&"again", "ЗАНОВО", _icon("reset"), WIDE_AT, WIDE)
	touch.add_plate(&"buy", "КУПИТЬ", _icon("shop"), WIDE_AT, WIDE)
	touch.add_plate(&"board", "СЕСТЬ", _icon("digger"), BOARD_AT, WIDE)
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
	show_modes(tool)
	touch.light_strip(index)


## In the seat of the excavator there are levers instead of tools, and one gets out instead of
## jumping. With null the tools are back.
func show_ride(seat: DiggerSeat) -> void:
	_ride = seat
	touch.show_strip(seat == null)
	touch.change_button(&"jump", {"icon": _icon("exit" if seat else "jump")})
	touch.sight = TouchControls.Sight.FAR if seat else TouchControls.Sight.DOT


## The player stands beside the excavator, or not any more.
func show_board(on: bool) -> void:
	if on != _can_board:
		_can_board = on
		touch.change_button(&"board", {"shown": on})


## Something that one has to know only once.
func tell(news: String) -> void:
	_show_hint(news, NEWS_TIME)


## What can be fitted to the tool in the hand, and what is. Without modifications there is nothing
## to choose.
func show_modes(tool: PlayerTool) -> void:
	var mods := Mods.along(tool.id)
	for i in MODES:
		var change := {"shown": not mods.is_empty() and i <= mods.size()}
		if change.shown:
			var one: StringName = mods[i - 1] if i else &""
			change.icon = Mods.icon(one) if one else tool.icon
			change.lit = one == tool.mod
		touch.change_button(MODE + str(i), change)
	touch.change_button(&"use", {"icon": Mods.icon(tool.mod) if tool.mod else tool.icon})
	var mod := Mods.of(tool.mod)
	_show_hint("%s. %s" % [mod.title, mod.hint] if mod else tool.hint, HINT_TIME)


## A lesson stands where the hints do, until another one or none; hints go before it.
func say(lesson: String) -> void:
	_lesson = lesson
	if _hint_left <= 0.0:
		_show_hint("", 0.0)


func _show_hint(text: String, seconds: float) -> void:
	_hint.text = text if text else _lesson
	# The strip is not always in the middle of the screen, and the words must not cover a button.
	var top := touch.global_position + touch.strip_top() - _safe.global_position
	_hint.offset_left = top.x - _safe.size.x * 0.5
	_hint.offset_right = _hint.offset_left
	_hint.offset_bottom = top.y - _safe.size.y - 18.0
	_hint.offset_top = _hint.offset_bottom - HINT_HEIGHT
	_hint_left = seconds if text else 0.0


## In an order the plate of the order stands for the meter. Nothing can be tuned, and what wipes
## everything is only in the pause.
func show_order(foreman: Foreman) -> void:
	var on := foreman != null
	_destroyed.visible = not on
	touch.change_button(&"tune", {"shown": not on})
	touch.change_button(&"reset", {"shown": not on})
	if on:
		order.start(foreman)
		panel.visible = false
		panel.restore()
		light(&"tune", false)
	else:
		order.stop()
		say("")
	offer(&"")


## The one wide button that is wanted now: to hand the work in, to begin again, or none.
func offer(action: StringName) -> void:
	for one: StringName in [&"hand_in", &"again", &"buy"]:
		touch.change_button(one, {"shown": one == action})


## A tool or a modification is being tried: here is what it costs, or how much is missing.
func offer_to_buy(id: StringName) -> void:
	var price := Career.price(id)
	if Career.can_buy(id):
		touch.change_button(&"buy", {"words": "КУПИТЬ " + Money.text(price)})
		offer(&"buy")
		say("")
		return
	offer(&"")
	var mod := Mods.of(id)
	var title: String = mod.title if mod else ToolCards.of(id).title
	say("Проба: %s. Не хватает %s" % [title, Money.text(price - Career.money())])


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


func lift_curtain() -> void:
	_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	Look.motion(_curtain).tween_property(_curtain, "color:a", 0.0, Look.SOFT)


## Once per frame while playing; `real` is not slowed down.
func follow(game: Game, real: float) -> void:
	if _hint_left > 0.0:
		_hint_left = maxf(_hint_left - real, 0.0)
		if _hint_left == 0.0 and _lesson:
			_show_hint("", 0.0)
	_hint.modulate.a = 1.0 if _hint_left == 0.0 else minf(_hint_left / 0.4, 1.0)
	_hint.visible = _hint_left > 0.0 or not _lesson.is_empty()
	var wait := game.player.tool().waiting()
	if wait > 0.0 or _was_waiting:
		touch.change_button(&"use", {"wait": wait})
	_was_waiting = wait > 0.0
	if _ride:
		touch.sight = TouchControls.Sight.NEAR if _ride.in_reach else TouchControls.Sight.FAR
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
