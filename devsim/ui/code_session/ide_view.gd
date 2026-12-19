extends Panel
## The editor window of the code session: file tab, gutter, code that types itself with key clicks
## and scrolls up, a bug that crawls along a line, the build status in the status bar.

const K := preload("res://ui/ui_kit.gd")
const HL := preload("res://ui/code_session/highlight.gd")
const LH := 28.0
const TOP := 52.0
const GUTTER := 70.0
const FONT := 20
const STATUS_H := 32.0
const CLICK_GAP := 0.045

var cps := 60.0
var _lines: Array[Dictionary] = []  # {bb, tone}
var _view: Control
var _content: Control
var _labels: Array[RichTextLabel] = []
var _typing: Array[RichTextLabel] = []
var _shown := 0.0
var _total := 0
var _click_t := 0.0
var _cursor: Panel
var _tab: Label
var _status: Label
var _build: Label
var _build_dot: Panel
var _blink := 0.0


func setup(w: float, h: float, project: String, intro: Array) -> void:
	size = Vector2(w, h)
	clip_contents = true
	add_theme_stylebox_override("panel", K.sb(Color("11152a"), 14, K.LINE, 2))
	var bar := K.pnl(self, Vector2(2, 2), Vector2(w - 4, 44), K.sb(Color("0c0f20"), 12))
	for i in 3:
		K.dot(
			bar, Vector2(22 + i * 22, 22), 6, [Color("ff6b6b"), Color("ffd166"), Color("7be08a")][i]
		)
	K.lbl(bar, project, Vector2(96, 10), 19, K.DIM, K.monob)
	var tab := K.pnl(bar, Vector2(300, 6), Vector2(200, 38), K.sb(Color("11152a"), 8))
	_tab = K.lbl(tab, "", Vector2(0, 7), 19, K.TEXT, K.mono, 200, HORIZONTAL_ALIGNMENT_CENTER)
	_view = Control.new()
	_view.position = Vector2(0, TOP)
	_view.size = Vector2(w, h - TOP - STATUS_H)
	_view.clip_contents = true
	_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_view)
	_content = Control.new()
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_view.add_child(_content)
	_cursor = K.pnl(self, Vector2.ZERO, Vector2(3, 22), K.sb(Color("ece9f7"), 1))
	var st := K.pnl(
		self, Vector2(2, h - STATUS_H - 2), Vector2(w - 4, STATUS_H), K.sb(Color("0c0f20"), 10)
	)
	_status = K.lbl(st, "", Vector2(18, 5), 16, K.DIM, K.mono)
	_build_dot = K.dot(st, Vector2(w - 250, STATUS_H * 0.5), 6, Color("7be08a"))
	_build = K.lbl(st, "Ашот онлайн", Vector2(w - 236, 5), 16, K.DIM, K.mono)
	for t: String in intro:
		_lines.append({"bb": HL.bb(t), "tone": ""})
	_relayout(0)
	_status.text = "Ln %d · UTF-8 · JavaScript" % _lines.size()


func visible_lines() -> int:
	return int((size.y - TOP - STATUS_H - 8.0) / LH)


func set_file(f: String) -> void:
	_tab.text = f


## Appends snippet lines and types them; a previous snippet still typing is finished at once.
func type_lines(lines: Array, tone: String) -> void:
	_finish()
	var first := _lines.size()
	_lines.append({"bb": "", "tone": ""})  # a blank line between snippets
	for t: String in lines:
		_lines.append({"bb": HL.bb(t), "tone": tone})
	_relayout(_lines.size() - first)
	_typing.clear()
	_total = 0
	for rt in _labels:
		if int(rt.get_meta("line")) > first:
			rt.visible_characters = 0
			_typing.append(rt)
			_total += rt.get_total_character_count()
	_shown = 0.0
	_status.text = "Ln %d · UTF-8 · JavaScript" % _lines.size()


func status(text: String, c: Color) -> void:
	_build.text = text
	_build.add_theme_color_override("font_color", c)
	(_build_dot.get_theme_stylebox("panel") as StyleBoxFlat).bg_color = c


## A red bug runs along one of the visible written lines.
func bug_crawl() -> void:
	var written: Array[RichTextLabel] = []
	for rt in _labels:
		if rt.get_total_character_count() > 6:
			written.append(rt)
	if written.is_empty():
		return
	var rt := written[randi() % written.size()]
	var bug := BugSprite.new()
	bug.position = Vector2(GUTTER + 6, TOP + _content.position.y + rt.position.y + LH * 0.5)
	add_child(bug)
	var len_px := minf(rt.get_content_width(), size.x - GUTTER - 40.0)
	var tw := create_tween()
	tw.tween_property(bug, "position:x", GUTTER + 6 + len_px, 0.8)
	tw.tween_property(bug, "modulate:a", 0.0, 0.25)
	tw.tween_callback(bug.queue_free)


func _process(delta: float) -> void:
	_blink += delta
	if not _typing.is_empty():
		_shown += cps * delta
		var left := int(_shown)
		var last: RichTextLabel = _typing[0]
		for rt in _typing:
			var n := rt.get_total_character_count()
			rt.visible_characters = clampi(left, 0, n)
			if left > 0:
				last = rt
			left -= n
		_click_t -= delta
		if _click_t <= 0.0:
			_click_t = CLICK_GAP
			Sfx.play("key", randf_range(0.85, 1.2), -9.0)
		var col := mini(last.visible_characters, last.get_total_character_count())
		_cursor.position = Vector2(
			last.position.x + col * 12.0, TOP + _content.position.y + last.position.y + 3
		)
		if int(_shown) >= _total:
			_typing.clear()
	_cursor.visible = not _typing.is_empty() or fmod(_blink, 1.0) < 0.6


func _finish() -> void:
	for rt in _typing:
		rt.visible_characters = -1
	_typing.clear()


## Rebuilds the visible tail of the file; `added` new lines slide in from below.
func _relayout(added: int) -> void:
	_labels.clear()
	for c in _content.get_children():
		c.free()  # not queue_free: the old lines must not linger for a frame
	var n := visible_lines()
	var first := maxi(0, _lines.size() - n - added)
	var y := 4.0
	for i in range(first, _lines.size()):
		var ln: Dictionary = _lines[i]
		if ln["tone"] != "":
			var band := Color(K.BUG, 0.09) if ln["tone"] == "risk" else Color(K.MINT, 0.09)
			K.pnl(_content, Vector2(GUTTER - 6, y), Vector2(size.x - GUTTER, LH), K.sb(band, 0))
		K.lbl(
			_content,
			str(i + 1),
			Vector2(8, y + 2),
			17,
			Color("3c4470"),
			K.mono,
			GUTTER - 20,
			HORIZONTAL_ALIGNMENT_RIGHT
		)
		var rt := RichTextLabel.new()
		rt.bbcode_enabled = true
		rt.text = ln["bb"]
		rt.fit_content = true
		rt.scroll_active = false
		rt.autowrap_mode = TextServer.AUTOWRAP_OFF
		rt.mouse_filter = Control.MOUSE_FILTER_IGNORE
		rt.position = Vector2(GUTTER, y)
		rt.size = Vector2(size.x - GUTTER - 10, LH)
		rt.add_theme_font_override("normal_font", K.mono)
		rt.add_theme_font_size_override("normal_font_size", FONT)
		rt.set_meta("line", i)
		_content.add_child(rt)
		_labels.append(rt)
		y += LH
	var scroll := maxi(0, _lines.size() - first - n)
	_content.position.y = 0.0
	if scroll > 0:
		create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT).tween_property(
			_content, "position:y", -scroll * LH, 0.25
		)


class BugSprite:
	extends Node2D
	var _t := 0.0

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var c := Color("ff5c7a")
		var w := sin(_t * 40.0) * 2.0
		for k in 3:
			var x := -5.0 + k * 5.0
			draw_line(Vector2(x, 0), Vector2(x - 2, -8 + w), c, 2.0)
			draw_line(Vector2(x, 0), Vector2(x - 2, 8 - w), c, 2.0)
		draw_line(Vector2(7, -2), Vector2(13, -7), c, 1.5)
		draw_line(Vector2(7, 2), Vector2(13, 7), c, 1.5)
		draw_circle(Vector2.ZERO, 7.0, c)
		draw_circle(Vector2(7, 0), 4.0, c.darkened(0.2))
