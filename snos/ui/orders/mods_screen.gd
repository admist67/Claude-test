class_name ModsScreen
extends Screen
## What can be done to one tool: its two modifications side by side, each with what it changes, its
## price, and whether it is fitted. Arrows lead to the other tools of the brigade.

signal asked(what: StringName)

const PAD := 24.0

## See ShopScreen.can_try.
var can_try := false

var _tool: StringName
## The modification of the last press, for whoever listens to `asked`.
var _touched := &""
var _purse := Purse.new()
var _note: Label
var _title: Label
var _cards := HBoxContainer.new()
var _first: Button


func _init(tool: StringName) -> void:
	super()
	name = "Mods"
	_tool = tool


func _build() -> void:
	var rows := column(22.0)
	page.add_child(rows)
	var head := header(" ", " ")
	_note = head.get_child(1).get_child(0)
	_title = head.get_child(1).get_child(1)
	for one: Array in [[-1, "Before", "back"], [1, "After", "next"]]:
		var made := button("", _turn.bind(one[0]), &"", one[2])
		made.name = one[1]
		made.custom_minimum_size.x = Look.TOUCH
		head.add_child(made)
	head.add_child(_purse)
	rows.add_child(head)
	_cards.add_theme_constant_override("separation", 22)
	_cards.size_flags_vertical = SIZE_EXPAND_FILL
	rows.add_child(_cards)


## The modification that was asked about last.
func touched() -> StringName:
	return _touched


func first() -> Control:
	return _first


func refresh() -> void:
	var mods := Mods.of_tool(_tool)
	var had := mods.filter(func(mod: Dictionary) -> bool: return Career.owns(mod.id)).size()
	_note.text = "ДОРАБОТКИ · ЕСТЬ %d ИЗ %d" % [had, mods.size()]
	_title.text = (ToolCards.of(_tool).title as String).to_upper()
	_purse.refresh()
	_first = null
	for old in _cards.get_children():
		_cards.remove_child(old)
		old.queue_free()
	for mod in mods:
		_cards.add_child(_card(mod))


## To the next tool that is there.
func _turn(way: int) -> void:
	var tools := Career.tools()
	_tool = tools[wrapi(tools.find(_tool) + way, 0, tools.size())]
	refresh()
	_cards.modulate.a = 0.0
	Look.motion(_cards).tween_property(_cards, "modulate:a", 1.0, Look.SOFT)


func _card(mod: Dictionary) -> Control:
	var own := Career.owns(mod.id)
	var fitted: bool = own and Mods.fitted(_tool) == mod.id
	var plate := PanelContainer.new()
	plate.size_flags_horizontal = SIZE_EXPAND_FILL
	plate.size_flags_stretch_ratio = 1.0
	var skin := Look.plate(
		Look.PLATE, Look.ORANGE if fitted else Look.HAIRLINE, 3 if fitted else 2, 33
	)
	skin.set_content_margin_all(PAD)
	skin.content_margin_top = 12
	plate.add_theme_stylebox_override("panel", skin)
	var rows := column(8.0)
	plate.add_child(rows)
	var picture := TextureRect.new()
	picture.texture = Mods.picture(mod.id)
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.size_flags_vertical = SIZE_EXPAND_FILL
	picture.mouse_filter = MOUSE_FILTER_IGNORE
	if not own and not Career.can_buy(mod.id):
		picture.modulate = Color(0.8, 0.8, 0.8)
	rows.add_child(picture)
	var line := row(14.0)
	var icon := TextureRect.new()
	icon.texture = Mods.icon(mod.id)
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.custom_minimum_size = Vector2(44, 44)
	icon.modulate = Look.ORANGE
	line.add_child(icon)
	line.add_child(Look.label((mod.title as String).to_upper(), &"Name"))
	rows.add_child(line)
	var words := Look.label(mod.line, &"Small")
	Look.tint(words, Look.BONE)
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.custom_minimum_size = Vector2(300, 66)
	rows.add_child(words)
	rows.add_child(_deal(mod, own, fitted))
	return plate


## To buy it, to fit it or to take it off; and to try it before.
func _deal(mod: Dictionary, own: bool, fitted: bool) -> Control:
	var line := row(12.0)
	line.custom_minimum_size.y = Look.TOUCH
	var main: Button
	if own:
		main = button("Снять" if fitted else "Поставить", _fit.bind(mod, not fitted), &"", "check")
		main.icon = load("res://ui/icons/%s.svg" % ("check" if fitted else "tune"))
		main.text = "СТОИТ" if fitted else "ПОСТАВИТЬ"
		main.name = "Fit"
	elif Career.can_buy(mod.id):
		main = button("Купить  " + Money.text(mod.price), _buy.bind(mod), &"Primary")
		main.name = "Buy"
	if main:
		main.size_flags_horizontal = SIZE_EXPAND_FILL
		line.add_child(main)
		if _first == null or main.name == "Buy" and _first.name != "Buy":
			_first = main
	else:
		var words := column(8.0)
		words.size_flags_horizontal = SIZE_EXPAND_FILL
		words.alignment = BoxContainer.ALIGNMENT_CENTER
		var lacks := Money.text(mod.price - Career.money())
		var said := "%s, не хватает %s" % [Money.text(mod.price), lacks]
		words.add_child(Look.label(said, &"Small"))
		var bar := HazardBar.new()
		bar.part = Career.money() / float(mod.price)
		words.add_child(bar)
		line.add_child(words)
	if can_try and not own:
		var attempt := button("Опробовать", _try.bind(mod), &"", "play")
		attempt.name = "Try"
		line.add_child(attempt)
	return line


func _try(mod: Dictionary) -> void:
	_touched = mod.id
	asked.emit(&"try")


func _fit(mod: Dictionary, on: bool) -> void:
	Mods.fit(_tool, mod.id if on else &"")
	Career.save()
	Feel.play(self, &"tick")
	refresh()
	_first.grab_focus(not Feel.by_pad)


func _buy(mod: Dictionary) -> void:
	if not Career.buy(mod.id):
		return
	Feel.play(self, &"bought")
	Settings.buzz(90, 0.9)
	refresh()
	_first.grab_focus(not Feel.by_pad)
