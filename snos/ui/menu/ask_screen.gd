class_name AskScreen
extends Screen
## A question before something that cannot be taken back.

signal agreed

var _question: String
var _stay: String
var _go: String
## Something is lost for good: then the bright button is the one that changes nothing.
var _loses := false
var _no: Button


func _init(question: String, stay: String, go: String, loses := false) -> void:
	super()
	_question = question
	_stay = stay
	_go = go
	_loses = loses
	cover = 0.75


func _build() -> void:
	var center := CenterContainer.new()
	page.add_child(center)
	var plate := PanelContainer.new()
	center.add_child(plate)
	var inner := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		inner.add_theme_constant_override("margin_" + side, 24)
	plate.add_child(inner)
	var rows := column(28.0)
	inner.add_child(rows)
	rows.add_child(Look.label(_question.to_upper(), &"Name"))
	var line := row()
	rows.add_child(line)
	_no = button(_stay, left.emit, &"Primary" if _loses else &"")
	_no.name = "No"
	var yes := button(_go, agreed.emit, &"" if _loses else &"Primary")
	yes.name = "Yes"
	for made: Button in [_no, yes]:
		made.add_theme_font_size_override("font_size", 46)
		made.custom_minimum_size.x = 280
		made.size_flags_horizontal = SIZE_EXPAND_FILL
		line.add_child(made)


func first() -> Control:
	return _no
