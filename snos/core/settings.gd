class_name Settings
extends RefCounted
## What the player has chosen for good: picture, sound, controls, the last map and the tools to
## take along. Every change acts and is written down at once; a broken file is as good as none.

## key -> value to start with, least, most. Yes and no, and texts, need no limits.
const SPECS := {
	"quality": [0, 0, 2],
	"fps": [60, 30, 60],
	"counters": [true],
	"loud_all": [1.0, 0.0, 1.0],
	"loud_effects": [1.0, 0.0, 1.0],
	"loud_nature": [0.7, 0.0, 1.0],
	"vibration": [true],
	"look": [1.0, 0.3, 2.5],
	"look_flipped": [false],
	"buttons": [1.0, 0.85, 1.2],
	"left_handed": [false],
	"last_map": [""],
	"left_behind": [[]],
	"seen_trophies": [0, 0, 99],
	"seen_finds": [0, 0, 99],
	"seen_parts": [0, 0, 99],
	"seen_yard": [false],
	"rides": [0, 0, 3],
}
## Shown on the screens of settings; the rest are memories of the game.
const SHOWN: Array[String] = [
	"quality",
	"fps",
	"counters",
	"loud_all",
	"loud_effects",
	"loud_nature",
	"vibration",
	"look",
	"look_flipped",
	"buttons",
	"left_handed",
]
## `finest` and `coarsest` are levels of FrameKeeper; the shadows and the grass are shares of what
## the map asks for, `ease` is the share of moving pieces, dust and splinters, see Demolition.ease.
const QUALITY: Array[Dictionary] = [
	{
		"title": "Авто",
		"line": "Полная чёткость. Если телефон не успевает, картинка сама становится проще.",
		"finest": 0,
		"coarsest": 3,
		"shadows": 1.0,
		"grass": 1.0,
		"ease": 1.0,
	},
	{
		"title": "Экономно",
		"line": "Чёткость до 80 %, трава и тени ближе, меньше обломков и пыли. Телефон не греется.",
		"finest": 2,
		"coarsest": 3,
		"shadows": 0.8,
		"grass": 0.6,
		"ease": 0.5,
	},
	{
		"title": "Красиво",
		"line":
		"Всегда полная чёткость, тени в полтора раза дальше. В больших обвалах будут рывки.",
		"finest": 0,
		"coarsest": 0,
		"shadows": 1.5,
		"grass": 1.0,
		"ease": 1.0,
	},
]
const BUSES := {"loud_all": &"Master", "loud_effects": &"Effects", "loud_nature": &"Nature"}
const SECTION := "game"

## Tells who listens which key has a new value.
static var news := News.new()
## Tests use a file of their own.
static var file := "user://settings.cfg"

static var _values := {}


class News:
	extends RefCounted
	signal changed(key: String)


static func _static_init() -> void:
	read()


## Reads the file, again if need be. What is missing, of the wrong kind or out of bounds falls back.
static func read() -> void:
	_values.clear()
	var saved := ConfigFile.new()
	var readable := FileAccess.file_exists(file) and saved.load(file) == OK
	for key: String in SPECS:
		var usual: Variant = SPECS[key][0]
		var found: Variant = saved.get_value(SECTION, key, usual) if readable else usual
		_values[key] = _checked(key, found)
	_apply_all()


static func value(key: String) -> Variant:
	return _values[key]


static func change(key: String, to: Variant) -> void:
	to = _checked(key, to)
	if _values[key] == to:
		return
	_values[key] = to
	_apply(key)
	_save()
	news.changed.emit(key)


## Only what the screens show: the chosen tools stay.
static func restore() -> void:
	for key in SHOWN:
		change(key, SPECS[key][0])


static func quality() -> Dictionary:
	return QUALITY[value("quality")]


## The tools that go along. New ones in a later version are taken without asking.
static func tools() -> Array[StringName]:
	var left: Array = value("left_behind")
	var taken: Array[StringName] = []
	for id in ToolCards.ids():
		if String(id) not in left:
			taken.append(id)
	return taken if not taken.is_empty() else ToolCards.ids()


## Takes a tool along or leaves it. Returns false if it is the last one: somebody must break things.
static func take_tool(id: StringName, along: bool) -> bool:
	var left: Array = (value("left_behind") as Array).duplicate()
	if along:
		left.erase(String(id))
	elif tools() == ([id] as Array[StringName]):
		return false
	elif String(id) not in left:
		left.append(String(id))
	change("left_behind", left)
	return true


static func last_map() -> MapCard:
	for card in Atlas.cards():
		if String(card.id) == value("last_map"):
			return card
	return null


## A short buzz in the hands, if the player wants any.
static func buzz(milliseconds: int, strength := 1.0) -> void:
	if value("vibration"):
		Input.vibrate_handheld(milliseconds, strength)


static func _checked(key: String, found: Variant) -> Variant:
	var spec: Array = SPECS[key]
	var usual: Variant = spec[0]
	if found is int and usual is float:
		found = float(found)
	if typeof(found) != typeof(usual) or found is float and not is_finite(found):
		return usual
	if key == "left_behind":
		return (found as Array).filter(func(id: Variant) -> bool: return id is String)
	return clamp(found, spec[1], spec[2]) if spec.size() > 1 else found


static func _apply_all() -> void:
	for key: String in SPECS:
		_apply(key)


static func _apply(key: String) -> void:
	if key == "fps":
		# A screen of 60 pictures a second keeps the pace better than a clock beside it.
		var hertz := DisplayServer.screen_get_refresh_rate()
		var by_screen: bool = value(key) == 60 and hertz > 0.0 and hertz < 61.0
		Engine.max_fps = 0 if by_screen else value(key)
	elif BUSES.has(key):
		var bus := AudioServer.get_bus_index(BUSES[key])
		var loudness: float = value(key)
		AudioServer.set_bus_mute(bus, loudness < 0.01)
		# The ear counts in ratios: half the slider should sound half as loud.
		AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(loudness * loudness, 0.0001)))


static func _save() -> void:
	var saved := ConfigFile.new()
	for key: String in SPECS:
		saved.set_value(SECTION, key, _values[key])
	saved.save(file)
