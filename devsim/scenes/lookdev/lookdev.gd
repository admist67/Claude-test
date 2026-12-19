extends Node3D
## The hero's rented room. Walk, look around, sit at the computer: the camera glides to the
## monitor and the code session (M01) opens over it; standing up keeps the order where it was.
## Capture presets (game arguments after --): --view=door|npc|wide|desk, --sit (seated at once).

const SEAT_FROM := Vector3(-0.87, 1.17, -1.05)  # eyes in the chair
const SEAT_AT := Vector3(-0.85, 1.07, -1.81)  # the middle of the monitor
const SEAT_FOV := 42.0
const DESK := Vector3(-0.85, 0.95, -1.45)  # where the prompt points
const SIT_RANGE := 1.9
const VIEWS := {
	"door": [Vector3(-0.1, 0, 1.7), Vector3(0.42, 1.0, -1.8)],
	"npc": [Vector3(0.95, 0, 0.25), Vector3(2.32, 1.5, -1.02)],
	"wide": [Vector3(1.62, 0, 1.68), Vector3(-0.9, 0.95, -1.0)],
	"desk": [Vector3(0.15, 0, -0.35), Vector3(-0.85, 0.95, -1.7)],
	"mug": [Vector3(0.05, 0, -1.05), Vector3(-0.42, 0.86, -1.62)],
	"shelf": [Vector3(0.35, 0, -0.15), Vector3(1.25, 1.15, -1.9)],
	"window": [Vector3(-0.75, 0, -1.0), Vector3(-1.0, 1.45, -6.0)],
}

const ORDER := "res://content/orders/ashot_site.json"
const FIRST_ORDER := "res://content/orders/ashot_card.json"  # the guided first order
const PRESETS := ["res://data/tuning/code_session.tres", "res://data/tuning/code_session_b.tres"]

var _far_screen: Material
var _near_screen: ShaderMaterial
var _session: CodeSession
var _tuning: CodeSessionTuning
var _order: Dictionary
var _cards: Dictionary

@onready var player: CharacterBody3D = $Player
@onready var hud: Control = $UI/Hud
@onready var touch: Control = $UI/Touch
@onready var screen: MeshInstance3D = $Desk/Monitor/Screen
@onready var ide: SubViewport = $IdeViewport
@onready var code_ui: Control = $UI/CodeSession
@onready var info: Control = $UI/Info


func _ready() -> void:
	touch.look.connect(player.look)
	hud.sit_pressed.connect(_sit)
	_far_screen = screen.material_override
	_near_screen = ShaderMaterial.new()
	_near_screen.shader = preload("res://view/shaders/screen_live.gdshader")
	_near_screen.set_shader_parameter("tex", ide.get_texture())
	ide.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_cards = CodeSession.load_json(CodeSession.CARDS_PATH)
	_tuning = load(PRESETS[0])
	code_ui.visible = false
	code_ui.leave_requested.connect(_stand)
	code_ui.restart_requested.connect(_new_session)
	code_ui.result_shown.connect(_on_result)
	code_ui.tutorial_finished.connect(_on_tutorial_done)
	hud.set_money(Profile.money)
	if has_node("/root/TuningPanel"):
		TuningPanel.action.connect(_on_debug)
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--view=") and VIEWS.has(a.substr(7)):
			_place(VIEWS[a.substr(7)][0], VIEWS[a.substr(7)][1])
		elif a == "--sit":
			sit_now.call_deferred()


func _process(_delta: float) -> void:
	hud.show_prompt(not player.seated and _can_sit())


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("interact"):
		if player.seated:
			_stand()
		elif _can_sit():
			_sit()


func _can_sit() -> bool:
	var cam: Camera3D = player.cam
	var to := DESK - cam.global_position
	return to.length() < SIT_RANGE and (-cam.global_basis.z).dot(to.normalized()) > 0.55


func _sit() -> void:
	if player.seated:
		return
	ide.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	screen.material_override = _near_screen
	player.sit(Transform3D.IDENTITY.translated(SEAT_FROM).looking_at(SEAT_AT), SEAT_FOV)
	touch.visible = false
	touch.set_process_input(false)
	hud.set_mode("code")
	info.visible = false
	if not _session or _session.over:
		_new_session()
	# the editor grows out of the monitor once the camera is close
	code_ui.visible = true
	code_ui.modulate.a = 0.0
	code_ui.pivot_offset = code_ui.size * 0.5
	code_ui.scale = Vector2(0.94, 0.94)
	var tw := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(code_ui, "modulate:a", 1.0, 0.3).set_delay(player.glide_s * 0.6)
	tw.tween_property(code_ui, "scale", Vector2.ONE, 0.35).set_delay(player.glide_s * 0.6)
	tw.chain().tween_callback(_screen_under_ui)
	if has_node("/root/TuningPanel"):
		TuningPanel.bind(_tuning, "M01", _debug_state)


## The live monitor is hidden by the session UI: back to the cheap procedural screen.
func _screen_under_ui() -> void:
	if player.seated:
		screen.material_override = _far_screen
		ide.render_target_update_mode = SubViewport.UPDATE_DISABLED


## Seated at the desk without the glide: the gym and the capture start here.
func sit_now() -> void:
	var g: float = player.glide_s
	player.glide_s = 0.01
	_sit()
	player.glide_s = g


func _new_session() -> void:
	_order = CodeSession.load_json(ORDER if Profile.tutorial_done else FIRST_ORDER)
	_session = CodeSession.new(_order, _cards, _tuning, Rng.next_seed())
	code_ui.begin(_session)
	var end_h := (int(_order["start_hour"]) + int(_order["hours"])) % 24
	hud.set_order(
		"%s · %s" % [_order["title"], _order["client"]],
		"до %02d:00  ·  %s" % [end_h, Profile.rub(int(_order["price"]))]
	)


## An order handed over: its pay goes to the balance (the tutorial's too, and it ends there).
func _on_result(r: Dictionary) -> void:
	Profile.add_order(int(r["money"]), _order.get("tutorial", false))
	hud.set_money(Profile.money)
	hud.set_order("Заказ сдан: %s ★" % r["stars"], "Сядь за компьютер за новым")


func _on_tutorial_done(skipped: bool) -> void:
	if skipped:
		Profile.skip_tutorial()
	_new_session()


func _on_debug(what: String) -> void:
	if not player.seated:
		return
	match what:
		"restart":
			_new_session()
		"tutorial":
			Profile.reset()
			hud.set_money(Profile.money)
			_new_session()
		"preset_a", "preset_b":
			_tuning = load(PRESETS[0 if what == "preset_a" else 1])
			TuningPanel.bind(_tuning, "M01", _debug_state)
			_new_session()


func _debug_state() -> String:
	if not _session:
		return ""
	var t := _session.totals()
	return (
		(
			"M01 час %d/%d · фокус %d · рука %d · колода %d · сброс %d"
			+ " · скрытых багов %d · найдено %d · ★ %.1f"
		)
		% [
			_session.turn,
			_session.hours(),
			_session.focus,
			_session.hand.size(),
			_session.deck.size(),
			_session.discard.size(),
			t["hidden"],
			t["known"],
			_session.predicted_stars(),
		]
	)


func _stand() -> void:
	if not player.seated:
		return
	player.stand()
	screen.material_override = _far_screen
	ide.render_target_update_mode = SubViewport.UPDATE_DISABLED
	code_ui.visible = false
	touch.visible = true
	touch.set_process_input(true)
	hud.set_mode("room")
	info.visible = true
	if has_node("/root/TuningPanel"):
		TuningPanel.unbind()


func _place(pos: Vector3, target: Vector3) -> void:
	player.global_position = pos
	var eye: Vector3 = pos + player.cam.position
	var d := target - eye
	player.rotation.y = atan2(-d.x, -d.z)
	player.cam.rotation.x = atan2(d.y, Vector2(d.x, d.z).length())
