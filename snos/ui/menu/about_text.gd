class_name AboutText
extends VBoxContainer
## Who made what the game stands on. The licences ask for it.

const FONTS := "res://ui/fonts/OFL.txt"


func _init() -> void:
	size_flags_horizontal = SIZE_EXPAND_FILL
	add_theme_constant_override("separation", 14)


func _ready() -> void:
	var name_of: String = ProjectSettings.get_setting("application/config/name")
	var version: String = ProjectSettings.get_setting("application/config/version")
	add_child(Look.label("%s, версия %s" % [name_of, version], &"Body"))
	_say("Все дома, инструменты, деревья и звуки сделаны для этой игры. Ломать можно всё.")
	_say("Движок Godot Engine, лицензия MIT. Шрифты Alumni Sans, Fira Sans и IBM Plex Mono, OFL.")
	add_child(HSeparator.new())
	_say(Engine.get_license_text(), 18)
	var fonts := FileAccess.get_file_as_string(FONTS)
	if fonts:
		add_child(HSeparator.new())
		_say(fonts, 18)


func _say(text: String, height := 24) -> void:
	var words := Look.label(text, &"Small")
	words.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	words.add_theme_font_size_override("font_size", height)
	add_child(words)
