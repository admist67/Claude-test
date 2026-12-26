class_name ShopScreen
extends Screen
## Tools for money. What is bought stays and goes along into every order.

const COLUMNS := 5
const TELL := 400.0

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
	var needed := order.must and not Career.owns(order.tool)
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


func first() -> Control:
	return _buy if _buy else _tile_of(_told)


func refresh() -> void:
	_note.text = (
		"КУПЛЕНО %d ИЗ %d · ВСЁ ЕДЕТ С ВАМИ НА КАЖДЫЙ НАРЯД"
		% [Career.tools().size(), ToolCards.ALL.size()]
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
	picture.texture = ToolCards.picture(card)
	rows.add_child(picture)
	rows.add_child(Look.label((card.title as String).to_upper(), &"Name"))
	var line := Look.label(card.line, &"Small")
	Look.tint(line, Look.BONE)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	line.custom_minimum_size = Vector2(TELL - 60.0, 58)
	rows.add_child(line)
	rows.add_child(_measures(card))
	var helps := Advice.helps_in(card.id)
	if helps and not Career.owns(card.id):
		var why := Look.label("Поможет в наряде № %d" % helps.number, &"Small")
		Look.tint(why, Look.ORANGE)
		rows.add_child(why)
	rows.add_child(_deal(card.id))
	if _buy:  # a gamepad comes back to the same tool
		_buy.focus_neighbor_left = _buy.get_path_to(_tile_of(card))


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
	if Career.owns(tool):
		var have := Look.label("УЖЕ В БРИГАДЕ", &"Figure")
		have.custom_minimum_size.y = Look.TOUCH
		have.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		Look.tint(have, Look.DUST)
		return have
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
