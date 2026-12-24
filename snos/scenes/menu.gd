class_name Menu
extends Node
## Main menu: the evening village behind, pages in front. Chooses the map and the tools and hands
## over to the game through the loading screen.

const GAME := "res://scenes/game.tscn"
const BACKDROP := "res://ui/menu/backdrop.tscn"
## Pictures that the living scene draws behind the still one before it takes over.
const WARM_UP := 6
const PARALLAX := 1.1

var _backdrop: Backdrop
## The scene has taken over from the still picture; that one comes back while pages cover both.
var _alive := false
var _leaving := false

@onready var pages: ScreenStack = $Front/Pages
@onready var _still: TextureRect = $Front/Still
@onready var _blink: ColorRect = $Front/Blink
@onready var _wind: AudioStreamPlayer = $Wind


func _ready() -> void:
	get_tree().paused = false
	Engine.time_scale = 1.0
	pages.keeps_last = true
	pages.emptied.connect(_ask_to_leave)
	pages.covered.connect(_on_covered)
	var main := MainScreen.new()
	main.name = "Main"
	main.asked.connect(_on_asked)
	pages.push(main)
	_blink.color = Look.INK
	Look.motion(_blink).tween_property(_blink, "color:a", 0.0, 0.35)
	_wind.volume_linear = 0.0
	_wind.play()
	Look.motion(_wind).tween_property(_wind, "volume_linear", 1.0, 2.5)
	_raise_the_village()


## The still picture is there with the first frame; the scene it was taken from follows.
func _raise_the_village() -> void:
	for i in 3:
		await get_tree().process_frame
	if _leaving:
		return
	_backdrop = (load(BACKDROP) as PackedScene).instantiate()
	_backdrop.cutting.connect(_on_cutting)
	add_child(_backdrop)
	await _backdrop.ready_to_show
	for i in WARM_UP:
		await get_tree().process_frame
	if _leaving:
		return
	_alive = true
	print("menu: alive")
	_backdrop.shown = pages.top().cover < 0.8
	var motion := Look.motion(_still)
	motion.tween_property(_still, "modulate:a", 0.0, 0.8)
	motion.tween_callback(func() -> void: _still.visible = _leaving or not _backdrop.shown)
	motion.tween_property(_still, "modulate:a", 1.0, 0.0)


func _on_covered(entirely: bool) -> void:
	if _alive:
		_backdrop.shown = not entirely
		_still.visible = entirely


func _on_cutting(seconds: float) -> void:
	var motion := Look.motion(_blink)
	motion.tween_property(_blink, "color:a", 1.0, seconds * 0.9)
	motion.tween_interval(0.12)
	motion.tween_property(_blink, "color:a", 0.0, seconds * 1.6)


func _on_asked(what: StringName) -> void:
	match what:
		&"play":
			var maps := MapsScreen.new()
			maps.name = "Maps"
			maps.asked.connect(_on_asked)
			_open(maps)
		&"start":
			start((pages.top() as MapsScreen).chosen())
		&"last":
			start(Settings.last_map())
		&"tools":
			var tools := ToolsScreen.new()
			tools.name = "Tools"
			_open(tools)
		&"settings":
			var settings := SettingsScreen.new()
			settings.name = "Settings"
			_open(settings)
		&"exit":
			_ask_to_leave()


func _open(page: Screen) -> void:
	pages.push(page)
	if _backdrop:
		_backdrop.lean(PARALLAX)


func _ask_to_leave() -> void:
	if _leaving:
		return
	var ask := AskScreen.new("Уходим с площадки?", "Остаться", "Выйти")
	ask.name = "Ask"
	ask.agreed.connect(get_tree().quit)
	pages.push(ask)


## The loading screen comes at once, everything else goes on behind it.
func start(card: MapCard) -> void:
	if _leaving or card == null:
		return
	_leaving = true
	Feel.play(self, &"go")
	Settings.buzz(45, 0.7)
	Settings.change("last_map", String(card.id))
	Game.chosen = card
	Look.motion(_wind).tween_property(_wind, "volume_linear", 0.0, 0.5)
	var loading := LoadingScreen.over(get_tree(), card)
	pages.hide()
	# While other threads read the map nothing may be read here, or both wait for each other for ever.
	if _backdrop:
		_alive = false
		_still.visible = true
		_still.modulate.a = 1.0
		_backdrop.queue_free()
		_backdrop = null
	loading.read_and_go([GAME, card.scene])


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_RESUMED:
		get_tree().paused = what == NOTIFICATION_APPLICATION_PAUSED
