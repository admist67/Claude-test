class_name TouchControls
extends Control
## Driving with fingers: steering on the left, pedals on the right, a swipe anywhere else turns the
## camera. Every finger is tracked on its own and may slide from one button to another.

signal looked(by: Vector2)

const EDGE := Vector2(64.0, 44.0)
const REACH := 26.0
const LOOK_SPEED := 0.0045
const IDLE := Color(1.0, 1.0, 1.0, 0.13)
const HELD := Color(1.0, 0.86, 0.62, 0.42)
const LINE := Color(1.0, 1.0, 1.0, 0.55)
const STEER_SIZE := Vector2(172.0, 172.0)
const GAS_SIZE := Vector2(148.0, 236.0)
const BRAKE_SIZE := Vector2(148.0, 172.0)
const HANDBRAKE_SIZE := Vector2(126.0, 126.0)
const SLIDER_SIZE := Vector2(400.0, 150.0)

var steer := 0.0
var gas := false
var brake := false
var handbrake := false

var _zones: Dictionary[StringName, Rect2] = {}
var _fingers: Dictionary[int, StringName] = {}
var _slide_from := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(_arrange)
	Settings.changed.connect(_arrange)
	_arrange()


func release() -> void:
	_fingers.clear()
	_refresh()


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		if event.pressed:
			var zone := _zone_at(event.position)
			_fingers[event.index] = zone
			if zone == &"slider":
				_slide_from = event.position.x
		else:
			_fingers.erase(event.index)
		_refresh()
	elif event is InputEventScreenDrag and _fingers.has(event.index):
		_drag(event)


func _drag(event: InputEventScreenDrag) -> void:
	match _fingers[event.index]:
		&"look":
			looked.emit(event.relative * LOOK_SPEED)
		&"slider":
			steer = clampf((event.position.x - _slide_from) / (SLIDER_SIZE.x * 0.42), -1.0, 1.0)
			queue_redraw()
		_:
			var zone := _zone_at(event.position)
			if zone != &"look" and zone != &"slider" and zone != _fingers[event.index]:
				_fingers[event.index] = zone
				_refresh()


func _zone_at(at: Vector2) -> StringName:
	for zone in _zones:
		if _zones[zone].grow(REACH).has_point(at):
			return zone
	return &"look"


func _refresh() -> void:
	var held := _fingers.values()
	gas = held.has(&"gas")
	brake = held.has(&"brake")
	handbrake = held.has(&"handbrake")
	if not held.has(&"slider"):
		steer = float(held.has(&"right")) - float(held.has(&"left"))
	queue_redraw()


func _arrange() -> void:
	_zones.clear()
	_fingers.clear()
	var bottom := size.y - EDGE.y
	var right := size.x - EDGE.x
	match Settings.steering:
		Settings.Steering.BUTTONS:
			var y := bottom - STEER_SIZE.y
			_zones[&"left"] = Rect2(Vector2(EDGE.x, y), STEER_SIZE)
			_zones[&"right"] = Rect2(Vector2(EDGE.x + STEER_SIZE.x + 34.0, y), STEER_SIZE)
		Settings.Steering.SLIDER:
			_zones[&"slider"] = Rect2(Vector2(EDGE.x, bottom - SLIDER_SIZE.y), SLIDER_SIZE)
	_zones[&"gas"] = Rect2(Vector2(right, bottom) - GAS_SIZE, GAS_SIZE)
	var brake_at := Vector2(right - GAS_SIZE.x - 34.0, bottom) - BRAKE_SIZE
	_zones[&"brake"] = Rect2(brake_at, BRAKE_SIZE)
	_zones[&"handbrake"] = Rect2(brake_at + Vector2(-24.0, -166.0), HANDBRAKE_SIZE)
	_refresh()


func _draw() -> void:
	var held := _fingers.values()
	for zone in _zones:
		var box := _zones[zone]
		_plate(box, HELD if held.has(zone) else IDLE)
		match zone:
			&"left":
				_arrow(box.get_center(), -1.0)
			&"right":
				_arrow(box.get_center(), 1.0)
			&"slider":
				_knob(box)
			&"gas":
				_pedal(box, 5)
				_caption(box, "ГАЗ")
			&"brake":
				_pedal(box, 3)
				_caption(box, "ТОРМОЗ")
			&"handbrake":
				var c := box.get_center() - Vector2(0.0, 8.0)
				draw_arc(c, 25.0, 0.0, TAU, 32, LINE, 4.0, true)
				draw_line(c - Vector2(0.0, 13.0), c + Vector2(0.0, 4.0), LINE, 5.0, true)
				draw_circle(c + Vector2(0.0, 13.0), 3.0, LINE)
				_caption(box, "РУЧНИК")


func _plate(box: Rect2, color: Color) -> void:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.border_color = Color(1.0, 1.0, 1.0, 0.28)
	style.set_border_width_all(2)
	style.set_corner_radius_all(int(minf(box.size.x, box.size.y) * 0.26))
	style.corner_detail = 10
	draw_style_box(style, box)


func _arrow(at: Vector2, way: float) -> void:
	var tip := at + Vector2(24.0 * way, 0.0)
	var tail := Vector2(-40.0 * way, 0.0)
	var line := PackedVector2Array([tip + tail + Vector2(0, -42), tip, tip + tail + Vector2(0, 42)])
	draw_polyline(line, LINE, 9.0, true)


func _knob(box: Rect2) -> void:
	var middle := box.get_center()
	var span := box.size.x * 0.36
	draw_line(
		middle - Vector2(span, 0.0), middle + Vector2(span, 0.0), LINE * Color(1, 1, 1, 0.6), 5.0
	)
	draw_line(middle - Vector2(0.0, 14.0), middle + Vector2(0.0, 14.0), LINE, 4.0)
	draw_circle(
		middle + Vector2(steer * span, 0.0), 40.0, Color(1.0, 0.92, 0.8, 0.6), true, -1.0, true
	)


func _pedal(box: Rect2, bars: int) -> void:
	var wide := box.size.x * 0.26
	var middle := box.get_center() - Vector2(0.0, 14.0)
	for i in bars:
		var y := (i - (bars - 1) * 0.5) * 24.0
		draw_line(middle + Vector2(-wide, y), middle + Vector2(wide, y), LINE, 6.0, true)


func _caption(box: Rect2, text: String) -> void:
	var at := Vector2(box.position.x, box.end.y - 16.0)
	var font := get_theme_default_font()
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, box.size.x, 18, LINE)
