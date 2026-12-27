class_name Feel
extends RefCounted
## What a thumb hears and feels: a click, a light buzz and a plate that gives way a little.

const SOUNDS := {
	&"tap": preload("res://audio/ui_tap_0.wav"),
	&"tick": preload("res://audio/ui_tick_0.wav"),
	&"back": preload("res://audio/ui_back_0.wav"),
	&"go": preload("res://audio/ui_go_0.wav"),
	&"goal": preload("res://audio/goal_0.wav"),
	&"bonus": preload("res://audio/bonus_0.wav"),
	&"miss": preload("res://audio/miss_0.wav"),
	&"stamp": preload("res://audio/stamp_0.wav"),
	&"coin": preload("res://audio/coin_0.wav"),
	&"bought": preload("res://audio/bought_0.wav"),
	&"found": preload("res://audio/found_0.wav"),
}
const GIVES := 0.96

## True once a gamepad or a keyboard was used last: then the focus has to be seen.
static var by_pad := false

## Lives at the root of the tree, so that a click is heard to its end while the scene changes.
static var _voice: AudioStreamPlayer


static func play(node: Node, sound: StringName) -> void:
	if not is_instance_valid(_voice):
		_voice = AudioStreamPlayer.new()
		_voice.stream = AudioStreamPolyphonic.new()
		_voice.bus = &"Interface"
		_voice.process_mode = Node.PROCESS_MODE_ALWAYS
		node.get_tree().root.add_child(_voice)
		_voice.play()
	if not _voice.playing:
		_voice.play()
	(_voice.get_stream_playback() as AudioStreamPlaybackPolyphonic).play_stream(SOUNDS[sound])


## Every button of the interface goes through here once.
static func wire(button: BaseButton, sound := &"tap") -> void:
	button.button_down.connect(
		func() -> void:
			play(button, sound)
			Settings.buzz(12, 0.35)
			button.pivot_offset = button.size * 0.5
			Look.motion(button).tween_property(button, "scale", Vector2.ONE * GIVES, 0.06)
	)
	button.button_up.connect(
		func() -> void: Look.motion(button).tween_property(button, "scale", Vector2.ONE, 0.14)
	)
	button.focus_entered.connect(
		func() -> void:
			if by_pad:
				play(button, &"tick")
	)


## Notes what the player holds in the hands.
static func notice(event: InputEvent) -> void:
	if event is InputEventScreenTouch or event is InputEventMouseButton:
		by_pad = false
	elif event is InputEventJoypadMotion:
		by_pad = by_pad or absf((event as InputEventJoypadMotion).axis_value) > 0.5
	elif event is InputEventJoypadButton or event is InputEventKey:
		by_pad = true
