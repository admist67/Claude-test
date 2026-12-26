class_name ToolsScreen
extends Screen
## All tools as on a list to tick off. The first touch tells about a tool, the next one takes it
## along or leaves it; a touch on the tick does so at once.

const COLUMNS := 5
const TELL := 400.0

var _tiles: Array[ToolTile] = []
var _count := Look.label("", &"Figure")
var _picture := TextureRect.new()
var _title := Look.label("", &"Name")
var _line := Look.label("", &"Body")
var _mods := Look.label("", &"Small")
var _measures: Array[Measure] = []
var _all: Button


func _build() -> void:
	var rows := column(22.0)
	page.add_child(rows)
	var head := header("Инструменты", "Галочка — берём с собой")
	head.add_child(_count)
	_all = button("Взять все", _take_all)
	_all.name = "All"
	head.add_child(_all)
	rows.add_child(head)
	var line := row(22.0)
	line.size_flags_vertical = SIZE_EXPAND_FILL
	rows.add_child(line)
	line.add_child(_grid())
	line.add_child(_teller())
	_tell(ToolCards.ALL[0])


func first() -> Control:
	return _tiles[0]


func refresh() -> void:
	var taken := Settings.tools()
	for tile in _tiles:
		tile.set_pressed_no_signal(tile.card.id in taken)
		tile.queue_redraw()
	_count.text = "%d/%d" % [taken.size(), _tiles.size()]
	_all.visible = taken.size() < _tiles.size()


func _grid() -> Control:
	var grid := GridContainer.new()
	grid.columns = COLUMNS
	grid.size_flags_horizontal = SIZE_EXPAND_FILL
	grid.add_theme_constant_override("h_separation", 14)
	grid.add_theme_constant_override("v_separation", 14)
	for card in ToolCards.ALL:
		var tile := ToolTile.new(card)
		Feel.wire(tile)
		tile.toggled.connect(_on_toggled.bind(tile))
		tile.focus_entered.connect(
			func() -> void:
				if Feel.by_pad:
					_tell(card)
		)
		_tiles.append(tile)
		grid.add_child(tile)
	return grid


func _teller() -> Control:
	var plate := PanelContainer.new()
	plate.custom_minimum_size.x = TELL
	var rows := column(10.0)
	plate.add_child(rows)
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_picture.size_flags_vertical = SIZE_EXPAND_FILL
	rows.add_child(_picture)
	rows.add_child(_title)
	_line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_line.custom_minimum_size = Vector2(TELL - 60.0, 74)
	rows.add_child(_line)
	Look.tint(_mods, Look.DUST)
	rows.add_child(_mods)
	rows.add_child(HSeparator.new())
	for measure in ToolCards.MEASURES:
		var one := row()
		var name_of := Look.label(measure.to_upper(), &"Note")
		name_of.size_flags_horizontal = SIZE_EXPAND_FILL
		one.add_child(name_of)
		var notches := Measure.new()
		_measures.append(notches)
		one.add_child(notches)
		rows.add_child(one)
	return plate


func _tell(card: Dictionary) -> void:
	_picture.texture = ToolCards.picture(card)
	_title.text = (card.title as String).to_upper()
	_line.text = card.line
	var mods := Mods.of_tool(card.id)
	var had := mods.filter(func(mod: Dictionary) -> bool: return Career.owns(mod.id))
	_mods.text = "Доработки: %d из %d" % [had.size(), mods.size()]
	if had.is_empty():
		_mods.text = "Доработки покупаются в «Бригаде»"
	for i in _measures.size():
		_measures[i].level = card.measures[i]
	for tile in _tiles:
		tile.told = tile.card == card


func _on_toggled(along: bool, tile: ToolTile) -> void:
	var only_ask := not tile.told and not tile.tick_touched and not Feel.by_pad
	_tell(tile.card)
	if only_ask:
		tile.set_pressed_no_signal(not along)
		return
	if not Settings.take_tool(tile.card.id, along):
		_shake(tile)
	refresh()


## The last tool stays: the plate says no.
func _shake(tile: ToolTile) -> void:
	Settings.buzz(60, 0.6)
	var home := tile.position.x
	var motion := Look.motion(tile)
	for way: float in [-10.0, 8.0, -5.0, 0.0]:
		motion.tween_property(tile, "position:x", home + way, 0.05)


func _take_all() -> void:
	for tile in _tiles:
		Settings.take_tool(tile.card.id, true)
	refresh()
	_tiles[0].grab_focus(not Feel.by_pad)
