class_name ShopScreen
extends Screen
## Tools for money. What is bought stays and goes along into every order. A tool that is there can
## get modifications, see ModsScreen.

signal asked(what: StringName)

const COLUMNS := 5
const TELL := 400.0

## Something may be tried in the yard of the brigade: nothing that is not finished would be lost.
var can_try := false

var _tiles: Array[ShopTile] = []
var _purse := Purse.new()
var _note: Label
var _plate := PanelContainer.new()
var _told: Dictionary
var _buy: Button


## Begins with this tool, or with the one that is wanted next.
func _init(tool := &"") -> void:
	super()
	var wanted := tool if tool else Advice.wanted()
	_told = ToolCards.of(wanted if wanted else Career.FIRST_TOOL)


## Opened from this order: begins with the tool it cannot do without.
static func for_order(order: Order) -> ShopScreen:
	var needed := order != null and order.must and not Career.owns(order.tool)
	var made := ShopScreen.new(order.tool if needed else &"")
	made.name = "Shop"
	return made


func _build() -> void:
	var rows := column(22.0)
	page.add_child(rows)
	var head := header("Магазин", " ")
	_note = head.get_child(1).get_child(0)
	head.add_child(_purse)
	rows.add_child(head)
	var line := row(22.0)
	line.size_flags_vertical = SIZE_EXPAND_FILL
	rows.add_child(line)
	line.add_child(_grid())
	_plate.custom_minimum_size.x = TELL
	line.add_child(_plate)


## The tool that is told about.
func told() -> StringName:
	return _told.id


func first() -> Control:
	return _buy if _buy else _tile_of(_told)


func refresh() -> void:
	var mods := Mods.ALL.filter(func(mod: Dictionary) -> bool: return Career.owns(mod.id)).size()
	_note.text = (
		"ИНСТРУМЕНТОВ %d ИЗ %d · ДОРАБОТОК %d ИЗ %d"
		% [Career.tools().size(), ToolCards.ALL.size(), mods, Mods.ALL.size()]
	)
	_purse.refresh()
	_tell(_told)


func _grid() -> Control:
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.size_flags_horizontal = SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	var cards := ToolCards.ALL.duplicate()
	cards.sort_custom(
		func(a: Dictionary, b: Dictionary) -> bool: return Career.PRICES[a.id] < Career.PRICES[b.id]
	)
	for card: Dictionary in cards:
		var tile := ShopTile.new(card)
		Feel.wire(tile)
		tile.pressed.connect(
			func() -> void:
				_tell(card)
				if Feel.by_pad and _buy:
					_buy.grab_focus()
		)
		tile.focus_entered.connect(
			func() -> void:
				if Feel.by_pad:
					_tell(card)
		)
		_tiles.append(tile)
		grid.add_child(tile)
	return grid


func _tile_of(card: Dictionary) -> ShopTile:
	for tile in _tiles:
		if tile.card == card:
			return tile
	return null


func _tell(card: Dictionary) -> void:
	_told = card
	for tile in _tiles:
		tile.told = tile.card == card
		tile.focus_neighbor_right = NodePath()
		tile.queue_redraw()
	for old in _plate.get_children():
		_plate.remove_child(old)
		old.queue_free()
	var rows := column(8.0)
	_plate.add_child(rows)
	var picture := TextureRect.new()
	picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	picture.size_flags_vertical = SIZE_EXPAND_FILL
	picture.size_flags_horizontal = SIZE_EXPAND_FILL
	picture.texture = ToolCards.picture(card)
	var top := row(8.0)
	top.size_flags_vertical = SIZE_EXPAND_FILL
	top.add_child(picture)
	rows.add_child(top)
	if can_try and not Career.owns(card.id):
		var attempt := _attempt()
		top.add_child(attempt)
		attempt.focus_neighbor_left = attempt.get_path_to(_tile_of(card))
		_tile_of(card).focus_neighbor_right = _tile_of(card).get_path_to(attempt)
	rows.add_child(Look.label((card.title as String).to_upper(), &"Name"))
	var line := Look.label(card.line, &"Small")
	Look.tint(line, Look.BONE)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.custom_minimum_size = Vector2(TELL - 60.0, 58)
	rows.add_child(line)
	if Career.owns(card.id):
		_buy = _tell_mods(rows, card.id)
		_buy.focus_neighbor_left = _buy.get_path_to(_tile_of(card))
		return
	rows.add_child(_measures(card))
	var helps := Advice.helps_in(card.id)
	if helps:
		var why := Look.label("Поможет в наряде № %d" % helps.number, &"Small")
		Look.tint(why, Look.ORANGE)
		rows.add_child(why)
	rows.add_child(_deal(card.id))
	if _buy:  # a gamepad comes back to the same tool
		_buy.focus_neighbor_left = _buy.get_path_to(_tile_of(card))


## To the walls in the yard with it, before it is bought.
func _attempt() -> Button:
	var made := button("Проба", asked.emit.bind(&"try"), &"", "play")
	made.name = "Try"
	made.custom_minimum_size = Vector2(112, 104)
	made.size_flags_vertical = SIZE_SHRINK_BEGIN
	made.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	made.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	made.add_theme_font_size_override("font_size", 28)
	return made


## What can still be done to a tool that is there. Returns the way to it.
func _tell_mods(rows: VBoxContainer, tool: StringName) -> Button:
	rows.add_child(HSeparator.new())
	for mod in Mods.of_tool(tool):
		var had := Career.owns(mod.id)
		var said := "есть" if had else Money.text(mod.price)
		var mark := TickRow.Mark.DONE if had else TickRow.Mark.OPEN
		rows.add_child(TickRow.new(mod.title, said, mark, not had))
	var can := Mods.of_tool(tool).any(func(mod: Dictionary) -> bool: return Career.can_buy(mod.id))
	var made := button("Доработки", asked.emit.bind(&"mods"), &"Primary" if can else &"", "tune")
	made.name = "Mods"
	rows.add_child(made)
	return made


func _measures(card: Dictionary) -> Control:
	var rows := column(2.0)
	for i in ToolCards.MEASURES.size():
		var one := row()
		var name_of := Look.label(ToolCards.MEASURES[i].to_upper(), &"Note")
		name_of.size_flags_horizontal = SIZE_EXPAND_FILL
		one.add_child(name_of)
		var notches := Measure.new()
		notches.level = card.measures[i]
		one.add_child(notches)
		rows.add_child(one)
	return rows


## The button to buy it, or why there is none.
func _deal(tool: StringName) -> Control:
	_buy = null
	var price: int = Career.PRICES[tool]
	if Career.can_buy(tool):
		_buy = button("Купить  " + Money.text(price), _on_bought.bind(tool), &"Primary")
		_buy.name = "Buy"
		_buy.add_theme_font_size_override("font_size", 50)
		return _buy
	var rows := column(10.0)
	rows.custom_minimum_size.y = Look.TOUCH
	rows.alignment = BoxContainer.ALIGNMENT_END
	rows.add_child(Look.label("Не хватает " + Money.text(price - Career.money()), &"Body"))
	var bar := HazardBar.new()
	bar.part = Career.money() / float(price)
	rows.add_child(bar)
	return rows


func _on_bought(tool: StringName) -> void:
	if not Career.buy(tool):
		return
	Feel.play(self, &"bought")
	Settings.buzz(90, 0.9)
	var tile := _tile_of(ToolCards.of(tool))
	refresh()
	tile.flash()
	tile.grab_focus(not Feel.by_pad)
