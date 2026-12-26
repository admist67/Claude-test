class_name ScreenStack
extends Control
## Pages on top of each other: opens and closes them, darkens what is behind, keeps the focus of a
## gamepad where it was, and takes every way back: the button, Escape, B and Android's gesture.

## Something else would like to know that the world behind can hardly be seen.
signal covered(entirely: bool)
## The way back was asked for on the last page.
signal emptied

const STEP := 36.0

## True keeps the last page: the way back then only says `emptied`.
var keeps_last := false
## Closes all pages at once, like Start on a gamepad ends the pause.
var closing_action := &""

var _pages: Array[Screen] = []
var _focus: Array[Control] = []
var _shade := ColorRect.new()


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	_shade.color = Color(Look.INK, 0.0)
	_shade.set_anchors_preset(PRESET_FULL_RECT)
	_shade.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_shade)


func top() -> Screen:
	return _pages.back() if not _pages.is_empty() else null


func depth() -> int:
	return _pages.size()


func push(page: Screen) -> void:
	var below := top()
	_focus.append(get_viewport().gui_get_focus_owner())
	_pages.append(page)
	page.left.connect(back)
	add_child(page)
	if below:
		_hide(below, false)
	_show(page, STEP)
	_point(page.first())


## One page back. False if there was none to leave.
func back() -> bool:
	if top() and top().turn_back():
		return true
	if _pages.size() <= (1 if keeps_last else 0):
		emptied.emit()
		return false
	_step_back()
	return true


func _step_back() -> void:
	Feel.play(self, &"back")
	var page: Screen = _pages.pop_back()
	var focus: Control = _focus.pop_back()
	_hide(page, true)
	var below := top()
	if below:
		_show(below, -STEP)
		_point(focus if is_instance_valid(focus) and focus.is_visible_in_tree() else below.first())
	else:
		_darken(0.0)
		emptied.emit()


## Takes this page away if it is on top, whatever it thinks of the way back.
func close(page: Screen) -> void:
	if top() == page:
		_step_back()


## Takes all pages away at once.
func clear() -> void:
	while not _pages.is_empty():
		_hide(_pages.pop_back(), true)
	_focus.clear()
	_darken(0.0)


func _show(page: Screen, from: float) -> void:
	page.visible = true
	page.mouse_behavior_recursive = MOUSE_BEHAVIOR_INHERITED
	page.focus_behavior_recursive = FOCUS_BEHAVIOR_INHERITED
	page.refresh()
	page.position.x = from
	page.modulate.a = 0.0
	var motion := Look.motion(page).set_parallel()
	motion.tween_property(page, "position:x", 0.0, Look.SOFT)
	motion.tween_property(page, "modulate:a", 1.0, Look.FAST)
	_darken(page.cover)


## It cannot be touched any more while it fades, but whatever comes instead can.
func _hide(page: Screen, for_good: bool) -> void:
	page.mouse_behavior_recursive = MOUSE_BEHAVIOR_DISABLED
	page.focus_behavior_recursive = FOCUS_BEHAVIOR_DISABLED
	var motion := Look.motion(page)
	motion.tween_property(page, "modulate:a", 0.0, Look.FAST)
	if for_good:
		motion.tween_callback(page.queue_free)
	else:
		# It may have come back in the meantime.
		motion.tween_callback(func() -> void: page.visible = page == top())


func _darken(cover: float) -> void:
	var entirely := cover > 0.8
	if not entirely:
		covered.emit(false)
	var motion := Look.motion(_shade)
	motion.tween_property(_shade, "color:a", cover, Look.SOFT)
	if entirely:
		motion.tween_callback(func() -> void: covered.emit(top() != null and top().cover > 0.8))


func _point(at: Control) -> void:
	if at:
		at.grab_focus(not Feel.by_pad)


func _input(event: InputEvent) -> void:
	Feel.notice(event)
	if _pages.is_empty() or not is_visible_in_tree():
		return
	if event.is_action_pressed(&"ui_cancel") and not event.is_echo():
		get_viewport().set_input_as_handled()
		back()
	elif closing_action and event.is_action_pressed(closing_action):
		get_viewport().set_input_as_handled()
		# A page that has its own way back takes it, and that is the end of it.
		while top() and not top().turn_back():
			if _pages.size() <= (1 if keeps_last else 0):
				emptied.emit()
				break
			_step_back()
	elif Feel.by_pad and get_viewport().gui_get_focus_owner() == null:
		_point(top().first())


## Android's gesture is told to the whole tree at once; pages come and go only after that.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST and is_visible_in_tree() and top():
		back.call_deferred()
