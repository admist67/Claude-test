class_name TuningPanel
extends PanelContainer
## Sliders of the test build. Values live in Tuning and act at once.

signal speed_test_asked

@onready var _list: VBoxContainer = $Rows/Scroll/List


func _ready() -> void:
	for key: String in Tuning.KNOBS:
		_add_knob(key)
	($Rows/Restore as Button).pressed.connect(restore)
	($Rows/SpeedTest as Button).pressed.connect(speed_test_asked.emit)


func _add_knob(key: String) -> void:
	var spec: Array = Tuning.KNOBS[key]
	var title := Label.new()
	title.theme_type_variation = &"Small"
	var slider := HSlider.new()
	slider.min_value = spec[2]
	slider.max_value = spec[3]
	slider.step = 1.0 if spec[3] > 20.0 else 0.05
	slider.custom_minimum_size = Vector2(0, 60)
	slider.set_meta("key", key)
	slider.value_changed.connect(
		func(to: float) -> void:
			Tuning.change(key, to)
			_write(title, key)
	)
	slider.set_value_no_signal(Tuning.value(key))
	_write(title, key)
	_list.add_child(title)
	_list.add_child(slider)


func _write(title: Label, key: String) -> void:
	var spec: Array = Tuning.KNOBS[key]
	var value := Tuning.value(key)
	title.text = "%s: %s" % [spec[0], "%d" % value if spec[3] > 20.0 else "×%.2f" % value]


## All values as they are in the released game.
func restore() -> void:
	Tuning.restore()
	for child in _list.get_children():
		if child is HSlider:
			(child as HSlider).value = Tuning.value(child.get_meta("key"))
