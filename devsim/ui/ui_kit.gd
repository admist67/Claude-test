class_name UiKit
extends RefCounted
## Building blocks of the flat game UI (ART_BIBLE "UI"): colors of meaning, fonts, panels,
## labels, bars, dots, stars and round buttons. Mint is only for what can be tapped.

const BG := Color(0.078, 0.094, 0.188, 0.84)  # #141830 at 84 %
const CARD := Color("171c38")
const LINE := Color("2f3763")
const TEXT := Color("ece9f7")
const DIM := Color("9aa1c6")
const WARM := Color("ffb35c")  # life: energy, money, people
const COLD := Color("6fb6ff")  # work: focus, progress
const MINT := Color("7be0b5")  # can be tapped
const BUG := Color("ff5c7a")  # bugs, deadlines
const T_UI := Color("5ec8ff")
const T_LOGIC := Color("c39bff")
const T_DATA := Color("ffcf66")
const T_NET := Color("ff9b6b")
const T_QA := Color("e4e7f7")

static var nun: Font  # Nunito ExtraBold: interface text
static var nun9: Font  # Nunito Black: headings and numbers
static var mono: Font  # JetBrains Mono: code
static var monob: Font


static func fonts() -> void:
	if nun:
		return
	mono = load("res://assets/fonts/JetBrainsMono-Regular.ttf")
	monob = load("res://assets/fonts/JetBrainsMono-Bold.ttf")
	nun = _variation("res://assets/fonts/Nunito-800.ttf")
	nun9 = _variation("res://assets/fonts/Nunito-900.ttf")


static func _variation(path: String) -> FontVariation:
	var fv := FontVariation.new()
	fv.base_font = load(path)
	fv.fallbacks = [monob]  # arrows, dots and checks that Nunito lacks
	return fv


static func sb(bg: Color, r := 14.0, border := Color(0, 0, 0, 0), bw := 0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.set_corner_radius_all(int(r))
	if bw > 0:
		s.border_color = border
		s.set_border_width_all(bw)
	s.anti_aliasing = true
	return s


static func pnl(parent: Control, pos: Vector2, size: Vector2, style: StyleBox) -> Panel:
	var p := Panel.new()
	p.position = pos
	p.size = size
	p.add_theme_stylebox_override("panel", style)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(p)
	return p


static func lbl(
	parent: Control,
	text: String,
	pos: Vector2,
	fsize: int,
	c: Color,
	font: Font = null,
	width := 0.0,
	align := HORIZONTAL_ALIGNMENT_LEFT
) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.add_theme_font_override("font", font if font else nun)
	l.add_theme_font_size_override("font_size", fsize)
	l.add_theme_color_override("font_color", c)
	if width > 0.0:
		l.size = Vector2(width, fsize * 1.4)
		l.horizontal_alignment = align
	parent.add_child(l)
	return l


static func pbar(
	parent: Control,
	pos: Vector2,
	size: Vector2,
	frac: float,
	fill: Color,
	bg := Color(1, 1, 1, 0.1)
) -> void:
	pnl(parent, pos, size, sb(bg, size.y * 0.5))
	if frac > 0.0:
		pnl(parent, pos, Vector2(maxf(size.x * frac, size.y), size.y), sb(fill, size.y * 0.5))


static func dot(
	parent: Control, center: Vector2, r: float, c: Color, border := Color(0, 0, 0, 0), bw := 0
) -> Panel:
	return pnl(parent, center - Vector2(r, r), Vector2(r, r) * 2.0, sb(c, r, border, bw))


## A row of five-point stars: `full` filled, the rest outlined (our fonts have no ★ glyph).
static func stars(parent: Control, pos: Vector2, full: int, total: int, r: float, c: Color) -> void:
	for i in total:
		var pts := PackedVector2Array()
		for k in 10:
			var a := -PI / 2.0 + k * PI / 5.0
			pts.append(Vector2(cos(a), sin(a)) * (r if k % 2 == 0 else r * 0.45))
		var center := pos + Vector2(r + i * r * 2.3, r)
		if i < full:
			var poly := Polygon2D.new()
			poly.polygon = pts
			poly.color = c
			poly.position = center
			parent.add_child(poly)
		else:
			var line := Line2D.new()
			pts.append(pts[0])
			line.points = pts
			line.width = maxf(1.5, r * 0.12)
			line.default_color = c
			line.joint_mode = Line2D.LINE_JOINT_ROUND
			line.position = center
			parent.add_child(line)


## A tappable button in the game style: mint ring or mint fill, Nunito Black text.
static func button(
	parent: Control, text: String, pos: Vector2, size: Vector2, fsize: int, filled := false
) -> Button:
	var b := Button.new()
	b.text = text
	b.position = pos
	b.size = size
	b.focus_mode = Control.FOCUS_NONE
	var r := minf(size.x, size.y) * 0.5
	var normal := sb(MINT if filled else Color(MINT, 0.16), r, MINT, 0 if filled else 4)
	var pressed := sb(
		MINT.lightened(0.25) if filled else Color(MINT, 0.34), r, MINT, 0 if filled else 4
	)
	for st in ["normal", "hover", "focus", "disabled"]:
		b.add_theme_stylebox_override(st, normal)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("hover_pressed", pressed)
	var fc := Color("10231c") if filled else MINT
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, fc)
	b.add_theme_font_override("font", nun9)
	b.add_theme_font_size_override("font_size", fsize)
	parent.add_child(b)
	return b
