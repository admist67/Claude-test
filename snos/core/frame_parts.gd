class_name FrameParts
extends RefCounted
## What the time of the last frame went to, in milliseconds.

signal measured

## From one picture to the next, with the waiting for the screen.
var whole := 0.0
## Physics ticks: calls from the physics engine, the scripts' share and the wait for its thread.
var physics := 0.0
## Everything else the scripts do in a frame.
var scripts := 0.0
## The processor's work on drawing, without waiting for the screen.
var drawing := 0.0
## The graphics chip's work, 0 if the phone hides it. Phones slow the chip down when it has time to
## spare, so this number alone does not tell that it is overloaded.
var picture := 0.0

var _tree: SceneTree
var _view: RID
var _drawn := 0
var _processed := 0
var _before_drawing := 0


func _init(tree: SceneTree) -> void:
	_view = tree.root.get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(_view, true)
	_drawn = Time.get_ticks_usec()
	_processed = _drawn
	_before_drawing = _drawn
	_tree = tree
	tree.process_frame.connect(_note_scripts)
	RenderingServer.frame_pre_draw.connect(_note_drawing)
	RenderingServer.frame_post_draw.connect(_note)


## Call it when nobody asks any more, or it would go on measuring for ever.
func stop() -> void:
	_tree.process_frame.disconnect(_note_scripts)
	RenderingServer.frame_pre_draw.disconnect(_note_drawing)
	RenderingServer.frame_post_draw.disconnect(_note)
	RenderingServer.viewport_set_measure_render_time(_view, false)


## The processor's part of the frame.
func busy() -> float:
	return physics + scripts + drawing


func _note_scripts() -> void:
	_processed = Time.get_ticks_usec()


func _note_drawing() -> void:
	_before_drawing = Time.get_ticks_usec()


func _note() -> void:
	var now := Time.get_ticks_usec()
	physics = (_processed - _drawn) / 1000.0
	scripts = (_before_drawing - _processed) / 1000.0
	whole = (now - _drawn) / 1000.0
	drawing = (
		RenderingServer.viewport_get_measured_render_time_cpu(_view)
		+ RenderingServer.get_frame_setup_time_cpu()
	)
	picture = RenderingServer.viewport_get_measured_render_time_gpu(_view)
	_drawn = now
	measured.emit()
