class_name Screen
extends Control
## One page of the interface. A ScreenStack opens it, sends it the way back and closes it.

## Asks the stack for the page before this one.
signal left

## Pages slide in: what hangs at the left edge of the screen reaches so far beyond it.
const BEYOND := 60.0

## How dark the world behind gets while this page is on top.
var cover := 0.9
## Everything that has to stay off the edges and the camera cutout goes in here.
var page := MarginContainer.new()


func _init() -> void:
	set_anchors_preset(PRESET_FULL_RECT)
	page.set_anchors_preset(PRESET_FULL_RECT)
	page.mouse_filter = MOUSE_FILTER_IGNORE


func _ready() -> void:
	add_child(page)
	_build()
	_keep_off_the_edges()
	get_viewport().size_changed.connect(_keep_off_the_edges)


## Puts the page together, once.
func _build() -> void:
	pass


## What a gamepad points at when the page opens.
func first() -> Control:
	return null


## The page is on top, again or for the first time: time to show what has changed meanwhile.
func refresh() -> void:
	pass


## Somebody wants to go back. True if the page does something else about it than close.
func turn_back() -> bool:
	return false


func _keep_off_the_edges() -> void:
	var side := int(Look.SIDE + Look.side_of(get_viewport()))
	page.add_theme_constant_override("margin_left", side)
	page.add_theme_constant_override("margin_right", side)
	page.add_theme_constant_override("margin_top", int(Look.EDGE))
	page.add_theme_constant_override("margin_bottom", int(Look.EDGE))


## A button with everything that belongs to it. `kind` is a variation of the theme.
func button(text: String, action: Callable, kind := &"", icon := "") -> Button:
	var made := Button.new()
	made.text = text.to_upper()
	made.theme_type_variation = kind
	made.custom_minimum_size.y = Look.TOUCH
	if icon:
		made.icon = load("res://ui/icons/%s.svg" % icon)
		made.expand_icon = false
	made.pressed.connect(action)
	Feel.wire(made)
	return made


## The line at the top: the way back, what this page is, and room for something at the right.
func header(title: String, note: String) -> HBoxContainer:
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 24)
	var back := button("", left.emit, &"", "back")
	back.name = "Back"
	back.custom_minimum_size.x = Look.TOUCH
	line.add_child(back)
	var words := VBoxContainer.new()
	words.add_theme_constant_override("separation", -8)
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.size_flags_horizontal = SIZE_EXPAND_FILL
	words.add_child(Look.label(note.to_upper(), &"Note"))
	words.add_child(Look.label(title.to_upper(), &"Name"))
	line.add_child(words)
	return line


## A stack of things with the usual gap.
static func column(gap := Look.GAP) -> VBoxContainer:
	var made := VBoxContainer.new()
	made.add_theme_constant_override("separation", int(gap))
	made.mouse_filter = MOUSE_FILTER_IGNORE
	return made


static func row(gap := Look.GAP) -> HBoxContainer:
	var made := HBoxContainer.new()
	made.add_theme_constant_override("separation", int(gap))
	made.mouse_filter = MOUSE_FILTER_IGNORE
	return made


## Two buttons in a row, for a gamepad: by itself it does not always find the way to the left.
static func side_by_side(left: Control, right: Control) -> void:
	left.focus_neighbor_right = NodePath("../%s" % right.name)
	right.focus_neighbor_left = NodePath("../%s" % left.name)


static func spring() -> Control:
	var made := Control.new()
	made.size_flags_horizontal = SIZE_EXPAND_FILL
	made.size_flags_vertical = SIZE_EXPAND_FILL
	made.mouse_filter = MOUSE_FILTER_IGNORE
	return made
