class_name ComicPage extends Control
## Shows one page of the comic. The panels appear one after another. A tap brings the next one at once.

signal read                    ## every panel is out
signal noise(kind: String)

const PAPER := Color("f6eeda")
const LINE := Color("15121a")
const LETTERS := preload("res://fonts/ComicNeue-Bold.ttf")
const LOUD := preload("res://fonts/Bangers-Regular.ttf")
const MARGIN := 8.0            ## from the edge of the paper to the panels
const GAP := 3.0               ## half the space between two panels
const FADE := 0.3
const TITLE := 34.0

var page := {}
var calm := false              ## the phone asks for less motion
var clock := 0.0
var _starts: Array[float] = [] ## when each panel appears
var _pictures: Array[Texture2D] = []
var _seen := 0                 ## how many panels have begun to appear


func open(which: Dictionary) -> void:
	page = which
	clock = 0.0
	_seen = 0
	_starts.clear()
	_pictures.clear()
	var at := 0.15
	for p: Dictionary in page.panels:
		_starts.append(at)
		_pictures.append(load("res://art/comics/%s.webp" % p.pic))
		var letters := 0
		for w: Array in p.words:
			letters += w[1].length()
		at += 0.9 + letters * 0.035   # time to look, and to read
	queue_redraw()


## Forget the pictures, which are big
func close() -> void:
	page = {}
	_pictures.clear()


func is_read() -> bool:
	return _seen == _starts.size()


func _process(dt: float) -> void:
	if page.is_empty() or not is_visible_in_tree() or clock > _starts[-1] + FADE:
		return
	clock += dt
	while _seen < _starts.size() and clock >= _starts[_seen]:
		for w: Array in page.panels[_seen].words:
			if w[0] == "sfx" and w[5].size() > 2:
				noise.emit(w[5][2])
		_seen += 1
		if is_read():
			read.emit()
	queue_redraw()


## Bring the next panel now, and the ones after it that much sooner
func hurry() -> void:
	if page.is_empty() or is_read():
		return
	var early := _starts[_seen] - clock
	for i in range(_seen, _starts.size()):
		_starts[i] -= early


## Bring every panel now
func finish() -> void:
	for i in range(_seen, _starts.size()):
		_starts[i] = clock


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		hurry()


## The part of the paper that holds the panels
func _sheet() -> Rect2:
	return Rect2(MARGIN, TITLE, size.x - MARGIN * 2.0, size.y - TITLE - MARGIN)


## The corners of a panel on the screen, with half a gap taken off where it meets another panel
func outline(p: Dictionary) -> PackedVector2Array:
	var sheet := _sheet()
	var pts := PackedVector2Array()
	for i in range(0, p.shape.size(), 2):
		pts.append(sheet.position + Vector2(p.shape[i], p.shape[i + 1]) * sheet.size)
	return Geometry2D.offset_polygon(pts, -GAP, Geometry2D.JOIN_MITER)[0]


static func around(pts: PackedVector2Array) -> Rect2:
	var r := Rect2(pts[0], Vector2.ZERO)
	for q in pts:
		r = r.expand(q)
	return r


func _draw() -> void:
	if page.is_empty():
		return
	draw_rect(Rect2(Vector2.ZERO, size), PAPER)
	var name_: String = page.title.to_upper()
	draw_string(LOUD, Vector2(MARGIN + 3.0, 26), name_, HORIZONTAL_ALIGNMENT_LEFT, -1, 25, LINE)
	for i in _seen:
		var t := 1.0 if calm else clampf((clock - _starts[i]) / FADE, 0.0, 1.0)
		_panel(page.panels[i], _pictures[i], t)
	draw_set_transform(Vector2.ZERO)


func _panel(p: Dictionary, picture: Texture2D, t: float) -> void:
	var pts := outline(p)
	var box := around(pts)
	var mid := box.get_center()
	var k := 1.0 + pow(1.0 - t, 2.0) * 0.12   # it lands on the page
	var fade := Color(1, 1, 1, t)
	draw_set_transform(mid - mid * k, 0.0, Vector2.ONE * k)
	var pic := picture.get_size()
	var cover := maxf(box.size.x / pic.x, box.size.y / pic.y)
	var uv := PackedVector2Array()
	for q in pts:
		uv.append((q - mid) / (pic * cover) + Vector2(0.5, 0.5))
	draw_polygon(pts, [fade], uv, picture)
	pts.append(pts[0])
	pts.append(pts[1])
	draw_polyline(pts, Color(LINE, t), 2.5, true)
	for w: Array in p.words:
		if w[0] == "sfx":
			_noise(w, box, k, mid, t)
	draw_set_transform(mid - mid * k, 0.0, Vector2.ONE * k)
	for w: Array in p.words:
		if w[0] != "sfx":
			_words(w, box, t)


func _letter_size() -> int:
	return int(clampf(roundf(minf(size.x / 26.0, size.y / 46.0)), 11.0, 22.0))


## The rectangle around some words, kept on its panel
func room_for(w: Array, box: Rect2) -> Rect2:
	var fs := _letter_size()
	var wide: float = w[4] * _sheet().size.x - 16.0
	var text: String = w[1].to_upper()
	var need := LETTERS.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_CENTER, wide, fs)
	var r := Rect2(Vector2.ZERO, Vector2(minf(need.x, wide) + 16.0, need.y + 9.0))
	r.position = box.position + Vector2(w[2], w[3]) * box.size - r.size / 2.0
	var free := box.grow(-6.0)
	r.position = r.position.clamp(free.position, (free.end - r.size).max(free.position))
	return r


func _words(w: Array, box: Rect2, t: float) -> void:
	var r := room_for(w, box)
	var fs := _letter_size()
	var back := StyleBoxFlat.new()
	back.set_border_width_all(2)
	back.border_color = Color(LINE, t)
	back.anti_aliasing = true
	var ink := LINE
	match w[0]:
		"box": back.bg_color = Color("ffe58a", t)
		"say":
			back.bg_color = Color(1, 1, 1, t)
			back.set_corner_radius_all(int(minf(16.0, r.size.y / 2.0)))
		"radio":
			back.bg_color = Color("d4fbf4", t)
			back.border_color = Color("0c7f86", t)
			back.set_corner_radius_all(4)
			back.corner_radius_top_left = 0
		"robot":
			back.bg_color = Color("1a0a10", t)
			back.border_color = Color("ff3b22", t)
			ink = Color("ff7a5c")
	draw_style_box(back, r)
	if w[0] == "say":
		_tail(r, box.position + Vector2(w[5][0], w[5][1]) * box.size, box, t)
	elif w[0] == "radio":   # two waves coming out of the corner
		for q: float in [6.0, 10.0]:
			draw_arc(r.position + Vector2(2, 2), q, PI * 1.02, PI * 1.48, 8, Color("d4fbf4", t), 2.0, true)
	draw_multiline_string(LETTERS, r.position + Vector2(8.0, 4.0 + LETTERS.get_ascent(fs)), w[1].to_upper(), HORIZONTAL_ALIGNMENT_CENTER, r.size.x - 16.0, fs, -1, Color(ink, t))


## The tail of a balloon, from its nearest edge toward the speaker, and never long
func _tail(r: Rect2, to: Vector2, box: Rect2, t: float) -> void:
	var up := to.y < r.get_center().y
	var y := r.position.y if up else r.end.y
	var x := clampf(to.x, r.position.x + 24.0, r.end.x - 24.0)
	var from := Vector2(x, y)
	if absf(to.y - y) < 13.0 or (to.y < y) != up:   # the speaker is behind the balloon, so point at least a little
		to.y = y - 13.0 if up else y + 13.0
	var tip := from + (to - from).limit_length(26.0)
	tip = tip.clamp(box.position, box.end)
	var into := 2.5 if up else -2.5
	var a := from + Vector2(-7, into)
	var b := from + Vector2(7, into)
	draw_colored_polygon([a, tip, b], Color(1, 1, 1, t))
	draw_polyline([a - Vector2(0, into * 0.6), tip, b - Vector2(0, into * 0.6)], Color(LINE, t), 2.0, true)


func _noise(w: Array, box: Rect2, k: float, mid: Vector2, t: float) -> void:
	var fs := int(w[4] * _letter_size() / 13.0)
	var wide := LOUD.get_string_size(w[1], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
	var at := box.position + Vector2(w[2], w[3]) * box.size
	at.x = clampf(at.x, box.position.x + wide / 2.0 + 8.0, maxf(box.position.x + wide / 2.0 + 8.0, box.end.x - wide / 2.0 - 8.0))
	draw_set_transform(mid + (at - mid) * k, w[5][0], Vector2.ONE * k * (1.0 + (1.0 - t) * 0.6))
	var from := Vector2(-wide / 2.0, fs * 0.36)
	draw_string_outline(LOUD, from + Vector2(2, 3), w[1], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, int(fs * 0.3), Color(LINE, t))
	draw_string_outline(LOUD, from, w[1], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, int(fs * 0.24), Color(LINE, t))
	draw_string(LOUD, from, w[1], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(Color(w[5][1]), t))
