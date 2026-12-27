class_name OrderPlan
extends Control
## The place from the air with a numbered plate over every order.

signal chosen_one(order: Order)
## A gamepad has pressed the number: on to what can be done about it.
signal entered

## Least distance between two numbers.
const APART := 84.0

var chosen: Order
var _pins: Array[PlanPin] = []
var _place: District = District.all()[0]
var _picture := _place.picture()


func _ready() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	clip_contents = true
	resized.connect(_lay_out)
	_lay_out()


## Whose numbers it shows, and where they are.
func show_orders(list: Array[Order], place: District) -> void:
	if place != _place:
		_place = place
		_picture = place.picture()
	for pin in _pins:
		remove_child(pin)
		pin.queue_free()
	_pins.clear()
	chosen = null
	for order in list:
		var pin := PlanPin.new(order)
		pin.pressed.connect(
			func() -> void:
				choose(order)
				if Feel.by_pad:
					entered.emit()
		)
		pin.focus_entered.connect(
			func() -> void:
				if Feel.by_pad:
					choose(order)
		)
		Feel.wire(pin, &"tick")
		_pins.append(pin)
		add_child(pin)
	_lay_out()


func choose(order: Order) -> void:
	chosen = order
	for pin in _pins:
		pin.chosen = pin.order == order
		if pin.chosen:
			pin.move_to_front()
	queue_redraw()
	chosen_one.emit(order)


func pin_of(order: Order) -> PlanPin:
	for pin in _pins:
		if pin.order == order:
			return pin
	return null


## Every order of the place as it stands now.
func refresh() -> void:
	for pin in _pins:
		pin.queue_redraw()
	queue_redraw()


func _scale() -> float:
	var whole := size / _place.fit
	var least := size / _place.shot  # no edge of the picture shows
	return maxf(minf(whole.x, whole.y), maxf(least.x, least.y))


func _at(x: float, z: float) -> Vector2:
	return size * 0.5 + Vector2(_place.middle.x - z, x - _place.middle.y) * _scale()


func _middle_of(box: Array) -> Vector2:
	return _at(box[0] + box[2] * 0.5, box[1] + box[3] * 0.5)


func _spot(order: Order) -> Vector2:
	var sum := Vector2.ZERO
	for box: Array in order.spots:
		sum += _middle_of(box)
	return sum / maxi(order.spots.size(), 1)


## Between several places there may be a house of another order: the line ends at one of its own.
func _nearest(order: Order, number: Vector2) -> Vector2:
	var best := _spot(order)
	var least := INF
	for box: Array in order.spots:
		var far := number.distance_to(_middle_of(box))
		if far < least:
			least = far
			best = _middle_of(box)
	return best


func _lay_out() -> void:
	for pin in _pins:
		var at := (_spot(pin.order) + pin.order.pin).clamp(pin.size * 0.5, size - pin.size * 0.5)
		pin.position = at - pin.size * 0.5
	# Requests of the day may be about neighbours: their numbers make room for each other.
	for i in _pins.size():
		for other: PlanPin in _pins.slice(0, i):
			var away: Vector2 = _pins[i].position - other.position
			if away.length() < APART and _pins[i].order.side:
				var way := 1.0 if other.position.x + APART < size.x - PlanPin.TOUCH else -1.0
				_pins[i].position.x = other.position.x + way * APART
	queue_redraw()


func _draw() -> void:
	var box := Rect2(Vector2.ZERO, size)
	var shown := size / _scale() / _place.shot
	var from := Vector2.ONE * 0.5 - shown * 0.5
	var points := Plates.outline(box, Look.CUT * 1.5)
	var places := PackedVector2Array()
	for point in points:
		places.append(from + point / size * shown)
	draw_polygon(points, [Color.WHITE], places, _picture)
	for pin in _pins:
		_draw_spots(pin.order)
	Plates.line(self, box, Look.CUT * 1.5, Look.HAIRLINE, 2.0)
	for pin in _pins:
		var open := Career.is_open(pin.order)
		var color := Color(Look.BONE, 0.8 if open else 0.35)
		if pin.order == chosen:
			color = Look.ORANGE
		var number := pin.position + pin.size * 0.5
		var spot := _nearest(pin.order, number)
		draw_line(number, spot, color, 2.5)
		draw_circle(spot, 6.0, color)


## What is gone is hatched, what waits has a frame.
func _draw_spots(order: Order) -> void:
	for box: Array in order.spots:
		var from := _at(box[0], box[1])
		var spot := Rect2(from, _at(box[0] + box[2], box[1] + box[3]) - from).abs()
		if Career.is_done(order):
			draw_rect(spot.grow(2.0), Color(Look.INK, 0.72))
			Plates.hatch(self, spot.grow(2.0), 10.0, 3.0, Color(Look.BONE, 0.35))
		elif Career.is_open(order) or order == chosen:
			if order == chosen:
				Plates.hatch(self, spot.grow(3.0), 10.0, 3.5, Color(Look.ORANGE, 0.75))
			var color := Look.ORANGE if order == chosen else Look.BONE
			draw_rect(spot.grow(3.0), color, false, 3.0 if order == chosen else 2.0)
