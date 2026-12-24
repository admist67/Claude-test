class_name MapsScreen
extends Screen
## Which map comes next. The chosen card tells more about itself below.

signal asked(what: StringName)

const FOOT := 124.0

var row_of_maps := MapRow.new()

var _cards: Array[MapCard]
var _about := Look.label("", &"Small")
var _facts := row(0.0)
var _tools: Button


func _init(cards: Array[MapCard] = Atlas.cards()) -> void:
	super()
	_cards = cards


func _build() -> void:
	var rows := column(24.0)
	page.add_child(rows)
	rows.add_child(header("Выбор карты", "Куда едем"))
	row_of_maps.size_flags_vertical = SIZE_EXPAND_FILL
	rows.add_child(row_of_maps)
	rows.add_child(_foot())
	row_of_maps.chosen_one.connect(_tell)
	row_of_maps.accepted.connect(asked.emit.bind(&"start"))
	row_of_maps.show_cards(_cards)
	row_of_maps.choose(maxi(_cards.find(Settings.last_map()), 0), true)


func chosen() -> MapCard:
	return _cards[row_of_maps.index]


func first() -> Control:
	return row_of_maps.tiles[row_of_maps.index]


func refresh() -> void:
	_tools.text = "ИНСТРУМЕНТЫ  %d/%d" % [Settings.tools().size(), ToolCards.ALL.size()]


func _foot() -> Control:
	var line := row(28.0)
	line.custom_minimum_size.y = FOOT
	var words := column(12.0)
	words.size_flags_horizontal = SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_END
	_about.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_about.max_lines_visible = 4
	Look.tint(_about, Look.BONE)
	_about.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	words.add_child(_about)
	words.add_child(_facts)
	line.add_child(words)
	var ways := row(12.0)
	ways.size_flags_vertical = SIZE_SHRINK_END
	_tools = button("", asked.emit.bind(&"tools"), &"", "hammer")
	_tools.name = "Tools"
	ways.add_child(_tools)
	var start := button("Начать снос", asked.emit.bind(&"start"), &"Primary")
	start.name = "Start"
	start.custom_minimum_size = Vector2(380, FOOT)
	ways.add_child(start)
	line.add_child(ways)
	return line


func _tell(_index: int) -> void:
	var card := chosen()
	_about.text = card.about
	for fact in _facts.get_children():
		fact.queue_free()
	for i in card.facts.size():
		if i > 0:
			var hair := VSeparator.new()
			hair.custom_minimum_size.x = 36
			_facts.add_child(hair)
		var fact := Look.label(card.facts[i].to_upper(), &"Note")
		Look.tint(fact, Look.ORANGE)
		_facts.add_child(fact)
	_about.modulate.a = 0.0
	Look.motion(_about).tween_property(_about, "modulate:a", 1.0, Look.SOFT)
