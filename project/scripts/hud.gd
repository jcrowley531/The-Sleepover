class_name Hud
extends Control
## The clock, Dad's temper, your nerve and messages, drawn on top of the night.

const GREEN := Color("#7be04f")
const LAMP := Color("#ffb45a")
const RED := Color("#ff5a4a")
const DARK := Color(0.07, 0.06, 0.15, 0.8)

var title_font: Font = load("res://assets/fonts/title.woff2")
var font: Font = load("res://assets/fonts/bold.woff2")
var time := ""
var progress := 0.0
var temper := 0.0
var awake := false
var nerve := 1.0
var toys := 3
var strikes := 0
var playing := true
var hiding := false
var snug := false
var headline := ""
var subline := ""
var tip := ""
var board := []
var notes := []
var _said := ""
var _said_at := -9999
var _peek := GradientTexture2D.new()


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_preset(PRESET_FULL_RECT)
	var g := Gradient.new()
	g.offsets = [0.0, 0.52, 0.8, 1.0]
	g.colors = [Color(0, 0, 0, 0), Color(0, 0, 0, 0), Color(0.01, 0.01, 0.03, 0.94), Color(0.01, 0.01, 0.03, 1)]
	_peek.gradient = g
	_peek.fill = GradientTexture2D.FILL_RADIAL
	_peek.fill_from = Vector2(0.5, 0.5)
	_peek.fill_to = Vector2(1.0, 0.5)
	_peek.width = 512
	_peek.height = 256


func clear() -> void:
	notes = []
	_said = ""


func add_note(text: String) -> void:
	notes.append([text, Time.get_ticks_msec()])
	if notes.size() > 4:
		notes.pop_front()


func say(text: String) -> void:
	_said = text
	_said_at = Time.get_ticks_msec()


func _text(f: Font, at: Vector2, s: String, px: int, c: Color, align := 0) -> void: # align: 0 left, 1 centre, 2 right
	at.x -= f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x * align / 2.0
	draw_string_outline(f, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, maxi(4, px / 5), Color(0.04, 0.03, 0.1, 0.8 * c.a))
	draw_string(f, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, c)


func _panel(r: Rect2, c: Color, radius := 10) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(radius)
	draw_style_box(s, r)


func _bar(r: Rect2, amount: float, c: Color) -> void:
	_panel(r, DARK, int(r.size.y / 2))
	if amount * r.size.x > r.size.y * 0.6:
		_panel(Rect2(r.position, Vector2(r.size.x * amount, r.size.y)), c, int(r.size.y / 2))


func _draw_alien(at: Vector2, r: float, c: Color) -> void:
	for s in [-1.0, 1.0]:
		draw_line(at + Vector2(s * 0.3, 0.6) * r, at + Vector2(s * 0.8, 1.5) * r, c, r * 0.32, true)
		draw_line(at + Vector2(s * 0.3, 0.3) * r, at + Vector2(s * 1.15, 0.0) * r, c, r * 0.28, true)
		draw_line(at + Vector2(s * 0.25, -0.8) * r, at + Vector2(s * 0.5, -1.45) * r, c, r * 0.14, true)
		draw_circle(at + Vector2(s * 0.5, -1.45) * r, r * 0.17, c, true, -1, true)
	draw_circle(at + Vector2(0, 0.5) * r, r * 0.55, c, true, -1, true)
	draw_circle(at + Vector2(0, -0.4) * r, r * 0.8, c, true, -1, true)
	for s in [-1.0, 1.0]:
		draw_circle(at + Vector2(s * 0.32, -0.42) * r, r * 0.24, Color("#10160e"), true, -1, true)


func _draw() -> void:
	var mid := size / 2
	var now := Time.get_ticks_msec()
	if snug:
		draw_texture_rect(_peek, Rect2(-size * 0.12, size * 1.24), false)
	elif playing and not hiding:
		draw_circle(mid, 3.5, Color(0, 0, 0, 0.5), true, -1, true)
		draw_circle(mid, 2.2, Color.WHITE, true, -1, true)
	# the night, from midnight to sunrise
	_text(title_font, Vector2(mid.x, 50), time, 38, Color("#f4f0d8"), 1)
	var line := Rect2(mid.x - 170, 66, 340, 8)
	_bar(line, progress, Color("#8fa6ff").lerp(LAMP, progress))
	draw_circle(Vector2(line.position.x - 18, 70), 9, Color("#f4f0d8"), true, -1, true)
	draw_circle(Vector2(line.position.x - 14, 67), 8, Color("#1a1838"), true, -1, true)
	draw_circle(Vector2(line.end.x + 18, 70), 8, LAMP, true, -1, true)
	# Dad's temper
	var pulse := 0.5 + 0.5 * sin(now / 110.0)
	var hot := GREEN.lerp(LAMP, clampf(temper * 2.0, 0, 1)).lerp(RED, clampf(temper * 2.0 - 1.0, 0, 1))
	_text(font, Vector2(28, 44), "Dad is awake!" if awake else "Dad's temper", 21, RED.lerp(Color.WHITE, pulse) if awake else Color.WHITE)
	_bar(Rect2(28, 56, 230, 18), temper, RED.lerp(LAMP, pulse) if awake else hot)
	# you
	var low := size.y - 34
	if playing:
		_text(font, Vector2(28, low - 58), "Nerve", 21, Color.WHITE if nerve > 0.3 or pulse > 0.5 else RED)
		_bar(Rect2(98, low - 73, 200, 18), nerve, GREEN if nerve > 0.5 else (LAMP if nerve > 0.3 else RED))
		for i in Sim.TOYS:
			_draw_alien(Vector2(46 + i * 44, low - 10), 13, GREEN if i < toys else Color(1, 1, 1, 0.16))
		var left := Sim.CHANCES - strikes
		_text(font, Vector2(172, low), "Last chance!" if left == 1 else "%d chances" % left, 21, LAMP if left == 1 else Color.WHITE)
	if nerve < 0.3 and playing and not awake:
		_text(title_font, Vector2(mid.x, size.y * 0.3), "Stick an alien, or you're a coward!", 34, RED.lerp(LAMP, pulse), 1)
	if not board.is_empty():
		_draw_board()
		return
	if headline != "":
		_text(title_font, Vector2(mid.x, size.y * 0.25), headline, 62, RED.lerp(LAMP, pulse), 1)
		_text(title_font, Vector2(mid.x, size.y * 0.25 + 70), subline, 62, Color.WHITE, 1)
	if now - _said_at < 2600:
		var w := font.get_string_size("Dad: " + _said, HORIZONTAL_ALIGNMENT_LEFT, -1, 28).x
		_panel(Rect2(mid.x - w / 2 - 20, size.y - 196, w + 40, 48), DARK)
		_text(font, Vector2(mid.x, size.y - 163), "Dad: " + _said, 28, Color("#ffd9c9"), 1)
	if tip != "":
		var w := font.get_string_size(tip, HORIZONTAL_ALIGNMENT_LEFT, -1, 23).x
		_panel(Rect2(mid.x - w / 2 - 16, size.y - 126, w + 32, 40), DARK)
		_text(font, Vector2(mid.x, size.y - 98), tip, 23, Color.WHITE, 1)
	notes = notes.filter(func(n): return now - n[1] < 6000)
	for i in notes.size():
		_text(font, Vector2(size.x - 28, 44 + i * 30), notes[i][0], 21, Color(1, 1, 1, clampf((6000 - now + notes[i][1]) / 800.0, 0, 1)), 2)


func _draw_board() -> void:
	var tall := 76.0 + board.size() * 46.0
	var r := Rect2(size.x / 2 - 380, size.y / 2 - tall / 2, 760, tall)
	_panel(r, Color(0.09, 0.08, 0.2, 0.95), 14)
	for c in [[24, "Kid", 0], [400, "Aliens stuck", 1], [540, "Night so far", 0]]:
		_text(font, r.position + Vector2(c[0], 40), c[1], 19, Color("#a9a6d3"), c[2])
	for i in board.size():
		var b: Array = board[i]
		var y: float = r.position.y + 58 + i * 46
		if b[3]:
			_panel(Rect2(r.position.x + 10, y, 740, 40), Color(1, 1, 1, 0.12), 8)
		var ink := (GREEN if b[3] else Color.WHITE) * (Color.WHITE if b[2] == "Still up" else Color(1, 1, 1, 0.55))
		_text(font, Vector2(r.position.x + 24, y + 28), b[0] + (" (you)" if b[3] else ""), 24, ink)
		_text(title_font, Vector2(r.position.x + 400, y + 29), str(b[1]), 26, ink, 1)
		_text(font, Vector2(r.position.x + 540, y + 28), b[2], 22, ink)
