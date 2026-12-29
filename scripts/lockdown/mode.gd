extends Node2D
## Lockdown, a way to play that stands on its own: this file handles its touches, pages and drawing, and rules.gd
## its rules. The rest of the game only knows how to open it. The README says how to take it out.

signal closed

const Rules := preload("res://scripts/lockdown/rules.gd")
const SAVE := "user://lockdown.cfg"
const TICK := 1.0 / 60.0
const THUMB := 46.0
const SLIDE := 0.45            ## seconds to move to the next room
const HOT := Color("ff8a1f")
const CYAN := Color("35d3d6")
const RED := Color("ff3b26")
const INK := Color("151d24")
const FLOOR := Color("1b2630")
## Sentries get new paint as the rooms get harder
const PAINT: Array[Color] = [Color(1, 1, 1), Color(0.75, 1.1, 1.3), Color(1.35, 1.2, 0.6), Color(0.75, 1.35, 0.8), Color(1.4, 0.75, 0.7)]

enum Page { NONE, INTRO, PLAY, PAUSED, OVER }

var page := Page.NONE
var rules: Rules
var best := 0
var rooms := 0                 ## the most rooms you have reached
var thumbs := [[], []]         ## where each thumb came down and where it is now: flying, shooting
var _fingers := [-1, -1]
var _screens: CanvasLayer
var _sound: Node
var _view: Node2D
var _pause: Button
var _best: Label
var _result: Label
var _title: Label
var _old: Rules.Room           ## the room you are leaving, while the picture slides
var _slide := 0.0
var _spin := 0.0
var _shake := 0.0
var _note := ""
var _note_age := 9.0
var _bits: Array[Dictionary] = []
var _art := {}
var _font: Font
var _zoom := 1.0
var _corner := Vector2.ZERO


func setup(screens: CanvasLayer, sound: Node, view: Node2D) -> void:
	_screens = screens
	_sound = sound
	_view = view
	_font = screens.BOLD
	for n: String in ["kestrel", "hull", "turret", "foot"]:
		_art[n] = load("res://art/sprites/%s.png" % n)
	var cfg := ConfigFile.new()
	if cfg.load(SAVE) == OK:
		best = cfg.get_value("best", "score", 0)
		rooms = cfg.get_value("best", "rooms", 0)
	_build()
	visible = false


func _build() -> void:
	var s := _screens
	var box: VBoxContainer = s._page("lockdown_intro")
	box.add_child(s._label("Lockdown", 40))
	box.add_child(s._label("Fight through the robots' base, room by room.", 17, s.PLAIN))
	for line: String in [
			"The walls burn. Touch one and you lose a drone.",
			"Left thumb flies, right thumb aims and fires, any way you like. The drone takes a moment to stop.",
			"Sentries aren't clever. Trick them into walls and into each other.",
			"Leave by any open door. Stay too long and the Warden comes, and nothing stops it."]:
		s._line(box, line, 15, Color(1, 1, 1, 0.85))
	_best = s._label("", 17)
	_best.add_theme_color_override("font_color", HOT)
	box.add_child(_best)
	box.add_child(s._button("Start", start))
	box.add_child(s._button("Quit to title", close, false))
	box = s._page("lockdown_paused")
	box.add_child(s._label("Paused", 34))
	box.add_child(s._button("Resume", _show.bind(Page.PLAY)))
	box.add_child(s._button("Start over", start, false))
	box.add_child(s._button("Quit to title", close, false))
	box = s._page("lockdown_over")
	_title = s._label("", 34)
	box.add_child(_title)
	_result = s._label("", 17, s.PLAIN)
	box.add_child(_result)
	box.add_child(s._button("Play again", start))
	box.add_child(s._button("Quit to title", close, false))
	_pause = s._button("II", _show.bind(Page.PAUSED), false)
	_pause.custom_minimum_size = Vector2(48, 48)
	_pause.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_pause.visible = false
	s.add_child(_pause)


## Come here from the title.
func open() -> void:
	rules = Rules.new()
	_begin()
	visible = true
	_view.visible = false
	_best.text = "Your best: %d points, room %d" % [best, rooms] if best else ""
	_best.visible = best > 0
	_show(Page.INTRO)


func close() -> void:
	_show(Page.NONE)
	visible = false
	_view.visible = true
	closed.emit()


func start(random_seed := 0) -> void:
	rules = Rules.new(random_seed)
	_begin()
	_show(Page.PLAY)


func _begin() -> void:
	rules.event.connect(_on_event)
	_old = null
	_slide = 0.0
	_bits.clear()
	_note_age = 9.0
	_shake = 0.0


func _show(p: Page) -> void:
	page = p
	for side in 2:
		_lift(side)
	_pause.visible = p == Page.PLAY
	if p != Page.PLAY:
		_sound.rotor(false)
	if p != Page.NONE:
		_screens.open(["", "lockdown_intro", "", "lockdown_paused", "lockdown_over"][p])


func _physics_process(_dt: float) -> void:
	if page != Page.PLAY:
		return
	_note_age += TICK
	_shake *= 0.88
	for b in _bits:
		b.age += TICK
		b.pos += b.vel * TICK
	_bits = _bits.filter(func(b: Dictionary) -> bool: return b.age < b.life)
	if _slide > 0.0:
		_slide -= TICK
		return
	_old = null
	_read_keys()
	rules.step(TICK)
	_sound.rotor(rules.down <= 0.0, rules.vel.length() / Rules.FLIGHT.ahead)
	if rules.over:
		_finish()


func _finish() -> void:
	var record := rules.score > best
	_title.text = "New best!" if record else "Out of drones"
	_result.text = "%d points\nRoom %d, %d sentries destroyed" % [rules.score, rules.room.number, rules.killed]
	if not record:
		_result.text += "\nYour best: %d" % best
	best = maxi(best, rules.score)
	rooms = maxi(rooms, rules.room.number)
	var cfg := ConfigFile.new()
	cfg.set_value("best", "score", best)
	cfg.set_value("best", "rooms", rooms)
	cfg.save(SAVE)
	_show(Page.OVER)


func _on_event(kind: String, at: Vector2) -> void:
	match kind:
		"gun", "cannon": _sound.play(kind)
		"chip":
			_sound.play("hit", 0.4)
			_burst(at, 3, 90.0, 0.2)
		"boom":
			_sound.play("boom")
			_burst(at, 16, 150.0, 0.5)
			_jolt(4.0)
		"lost":
			_sound.play("bigboom")
			_burst(at, 30, 190.0, 0.8)
			_jolt(9.0)
			Input.vibrate_handheld(80)
		"swept":
			_sound.play("good")
			_say("Room swept  +%d" % (Rules.SWEEP * rules.room.total))
		"extra":
			_sound.play("good")
			_say("Extra drone")
		"warden":
			_sound.play("warn")
			_say("The Warden is coming. Get out!")
		"room":
			_bits.clear()
			_note_age = 9.0
			_slide = 0.0 if _view.calm else SLIDE


func _say(text: String) -> void:
	_note = text
	_note_age = 0.0


func _jolt(n: float) -> void:
	if not _view.calm:
		_shake = maxf(_shake, n)


func _burst(at: Vector2, n: int, speed: float, life: float) -> void:
	for i in n:
		_bits.append({"pos": at, "vel": Vector2.from_angle(randf() * TAU) * randf() * speed, "age": 0.0, "life": life * randf_range(0.5, 1.0), "smoke": i % 3 == 0})


# ---- Thumbs and keys

func _unhandled_input(event: InputEvent) -> void:
	if page == Page.NONE:
		return
	if event is InputEventScreenTouch:
		if event.pressed and page == Page.PLAY:
			var side := 0 if event.position.x < _view.size.x / 2.0 else 1
			if _fingers[side] == -1:
				_fingers[side] = event.index
				thumbs[side] = [event.position, event.position]
				if side == 1:   # a tap shoots straight ahead
					rules.fire = rules.ahead()
		elif not event.pressed:
			_lift(_fingers.find(event.index))
	elif event is InputEventScreenDrag and page == Page.PLAY:
		_push(_fingers.find(event.index), event.position)
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_P, KEY_ESCAPE]:
		_back()


func _push(side: int, at: Vector2) -> void:
	if side < 0:
		return
	var from: Vector2 = thumbs[side][0]
	var way := (at - from) / THUMB
	if way.length() > 1.0:   # the stick follows a thumb that slides too far
		from = at - way.normalized() * THUMB
		way = way.normalized()
	thumbs[side] = [from, at]
	if side == 0:
		rules.move = way if way.length() > 0.15 else Vector2.ZERO
	elif way.length() > 0.25:
		rules.fire = way


func _lift(side: int) -> void:
	if side < 0:
		return
	_fingers[side] = -1
	thumbs[side] = []
	if rules:
		if side == 0:
			rules.move = Vector2.ZERO
		else:
			rules.fire = Vector2.ZERO


func _read_keys() -> void:
	var held := func(a: Key, b: Key) -> float:
		return 1.0 if Input.is_physical_key_pressed(a) or Input.is_physical_key_pressed(b) else 0.0
	var way := Vector2(held.call(KEY_RIGHT, KEY_D) - held.call(KEY_LEFT, KEY_A), held.call(KEY_DOWN, KEY_S) - held.call(KEY_UP, KEY_W))
	if _fingers[0] == -1:
		rules.move = way
	if _fingers[1] == -1:
		rules.fire = Vector2.ZERO
		if Input.is_physical_key_pressed(KEY_SPACE):
			rules.fire = _toward_nearest()


## Keys can't aim, so Space fires at the nearest sentry in plain sight, or straight ahead.
func _toward_nearest() -> Vector2:
	var best := Vector2.ZERO
	for s in rules.room.sentries:
		var to: Vector2 = s.pos - rules.pos
		if (best == Vector2.ZERO or to.length() < best.length()) and rules.clear(rules.pos, s.pos):
			best = to
	return best if best != Vector2.ZERO else rules.ahead()


func _back() -> void:
	match page:
		Page.PLAY: _show(Page.PAUSED)
		Page.PAUSED: _show(Page.PLAY)
		Page.INTRO, Page.OVER: close()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_APPLICATION_FOCUS_OUT:
			if page == Page.PLAY:
				_show(Page.PAUSED)
		NOTIFICATION_WM_GO_BACK_REQUEST:   # after the rest of the game has seen it, so that it doesn't quit
			_back.call_deferred()


# ---- Drawing

func _process(dt: float) -> void:
	if page == Page.NONE:
		return
	if page == Page.PLAY:
		_spin = fmod(_spin + dt * 47.0, TAU * 100.0)
	var top: float = _view.top
	_pause.offset_left = -60
	_pause.offset_right = -12
	_pause.offset_top = top + 8
	_pause.offset_bottom = top + 56
	queue_redraw()


func _draw() -> void:
	if page == Page.NONE or rules == null:
		return
	# The whole room is always in sight, between the score and the thumbs.
	var size: Vector2 = _view.size
	var top: float = _view.top + 64.0
	var space := Vector2(size.x - 16.0, size.y - top - 118.0)
	_zoom = minf(space.x / (Rules.SIZE.x + Rules.THICK), space.y / (Rules.SIZE.y + Rules.THICK))
	_corner = Vector2((size.x - Rules.SIZE.x * _zoom) / 2.0, top + Rules.THICK * _zoom / 2.0)
	if _shake > 0.3:
		_corner += Vector2(randf() - 0.5, randf() - 0.5) * _shake
	_flat()
	draw_rect(Rect2(-_corner / _zoom, size / _zoom).grow(20.0), INK)
	if _slide > 0.0 and _old:
		var k := smoothstep(0.0, 1.0, 1.0 - _slide / SLIDE)
		var way := -Vector2(rules.room.from) * Rules.SIZE
		var home := _corner
		_corner = home - way * k * _zoom
		_draw_room(_old, false)
		_corner = home + way * (1.0 - k) * _zoom
		_draw_room(rules.room, true)
		_draw_you()
		_corner = home
	else:
		_old = rules.room
		_draw_room(rules.room, true)
		_draw_shots()
		if rules.down <= 0.0 and not rules.over:
			_draw_you()
		if rules.warden_out:
			_draw_warden()
		_draw_bits()
	draw_set_transform(Vector2.ZERO)
	# The next room slides in behind the score and the thumbs
	draw_rect(Rect2(0, 0, size.x, top - 4.0), INK)
	draw_rect(Rect2(0, top + (Rules.SIZE.y + Rules.THICK) * _zoom + 4.0, size.x, size.y), INK)
	_draw_score(size)
	if page == Page.PLAY:
		_draw_thumbs(size)


func _flat() -> void:
	draw_set_transform(_corner, 0.0, Vector2.ONE * _zoom)


func _put(pic: String, at: Vector2, ang: float, big: float, tint := Color.WHITE, lean := Vector2.ONE) -> void:
	var t: Texture2D = _art[pic]
	draw_set_transform(_corner + at * _zoom, ang, lean * big * _zoom / 3.0)
	draw_texture(t, -t.get_size() / 2.0, tint)


func _draw_room(room: Rules.Room, robots: bool) -> void:
	_flat()
	draw_rect(Rect2(Vector2.ZERO, Rules.SIZE), FLOOR)
	for x in range(1, Rules.COLS * 2):
		draw_line(Vector2(x * 80, 0), Vector2(x * 80, Rules.SIZE.y), Color(1, 1, 1, 0.035), 2.0)
	for y in range(1, Rules.ROWS * 2):
		draw_line(Vector2(0, y * 80), Vector2(Rules.SIZE.x, y * 80), Color(1, 1, 1, 0.035), 2.0)
	for side in Rules.SIDES:   # a light on the floor at each way out
		if side != room.from:
			var at := Rules.SIZE / 2.0 + Vector2(side) * (Rules.SIZE / 2.0 - Vector2(24, 24))
			var tip := Vector2(side) * 9.0
			var wing := tip.orthogonal() * 1.5
			draw_colored_polygon(PackedVector2Array([at + tip, at - tip * 0.4 + wing, at - tip * 0.4 - wing]), Color(CYAN, 0.55))
	var heat := 0.5 if _view.calm else 0.5 + 0.5 * sin(Time.get_ticks_msec() / 260.0)
	for w in room.walls:
		draw_rect(w.grow(7.0), Color(HOT, 0.07 + 0.05 * heat))
		draw_rect(w.grow(3.0), Color(HOT, 0.16 + 0.08 * heat))
	for w in room.walls:
		draw_rect(w, Color("6d2a10"))
	for w in room.walls:
		draw_rect(w.grow(-2.5), HOT.lerp(Color("ffd257"), 0.35 * heat))
	for w in room.walls:
		draw_rect(w.grow(-4.8), Color("fff0c4"))
	# The door you came through
	draw_rect(room.gate, Color("46535d"))
	for i in 7:
		var across := Vector2(room.gate.size.x * (i + 0.5) / 7.0, room.gate.size.y / 2.0) if room.from.y else Vector2(room.gate.size.x / 2.0, room.gate.size.y * (i + 0.5) / 7.0)
		draw_circle(room.gate.position + across, 2.6, RED)
	if robots:
		for s in room.sentries:
			_draw_sentry(s, PAINT[(room.number - 1) / 3 % PAINT.size()])


func _draw_sentry(s: Rules.Sentry, paint: Color) -> void:
	var ang := s.face.angle() + PI / 2.0
	_flat()
	draw_circle(s.pos + Vector2(4, 7), 17.0, Color(0, 0, 0, 0.3))
	for i in 4:
		var out := Vector2(-17 if i % 2 == 0 else 17, -12 if i < 2 else 12)
		var stride := sin(s.walked * 0.28 + (0.0 if i in [0, 3] else PI)) * 4.0
		var foot := s.pos + (out + Vector2(0, stride)).rotated(ang)
		draw_line(s.pos, foot, Color("3a454d"), 5.0)
		_put("foot", foot, ang, 0.5)
		_flat()
	_put("hull", s.pos, ang, 0.52, paint)
	_put("turret", s.pos, ang, 0.52, paint)
	_flat()
	if s.aiming > 0.0:
		draw_circle(s.pos + s.face * 22.0, 3.0 + 9.0 * (0.32 - s.aiming), RED)


func _draw_you() -> void:
	var ang := rules.aim + rules.bank * 0.1
	var lean := Vector2(1.0 - absf(rules.bank) * 0.14, 1.0)
	_put("kestrel", rules.pos + Vector2(7, 11), ang, 0.72, Color(0, 0, 0, 0.35), lean)
	_put("kestrel", rules.pos, ang, 0.72, Color.WHITE, lean)
	draw_set_transform(_corner + rules.pos * _zoom, ang, lean * 0.72 * _zoom)
	var rotors: Array = Rules.FLIGHT.rotors
	for i in rotors.size():
		var at := Vector2(rotors[i][0], rotors[i][1])
		draw_circle(at, rotors[i][2], Color(0.85, 0.95, 1.0, 0.16))
		for k in 2:
			var blade: Vector2 = Vector2.from_angle(_spin * (1.0 if i % 2 else -1.0) + i + k * PI / 2.0) * rotors[i][2]
			draw_line(at - blade, at + blade, Color(0.1, 0.13, 0.16, 0.55), 1.8, true)
	_flat()


## A spinning ring of blades around one red lens
func _draw_warden() -> void:
	_flat()
	var turn := _spin * 0.12
	var at := rules.warden
	draw_circle(at, 34.0, Color(RED, 0.12))
	for i in 6:
		var a := turn + i * TAU / 6.0
		draw_primitive([at + Vector2.from_angle(a) * 15.0, at + Vector2.from_angle(a + 0.55) * 27.0, at + Vector2.from_angle(a + 0.8) * 15.0], [Color("cfd8dc"), Color("eef3f5"), Color("7d8a92")], [])
	draw_circle(at, 18.0, Color("2b3842"), true, -1, true)
	draw_arc(at, 17.0, 0, TAU, 32, Color("cfd8dc"), 2.5, true)
	var look := (rules.pos - at).limit_length(6.0)
	draw_circle(at + look, 7.5, RED, true, -1, true)
	draw_circle(at + look, 3.0, Color("ffe3c0"), true, -1, true)


func _draw_shots() -> void:
	_flat()
	for s in rules.shots:
		var way := s.vel.normalized()
		if s.by == null:
			draw_line(s.pos - way * 13.0, s.pos, Color("fff0a8"), 4.5)
		else:
			draw_line(s.pos - way * 16.0, s.pos, Color(RED, 0.5), 7.0)
			draw_circle(s.pos, 5.5, RED, true, -1, true)
			draw_circle(s.pos, 2.6, Color("ffe3c0"), true, -1, true)


func _draw_bits() -> void:
	_flat()
	for b in _bits:
		var k: float = b.age / b.life
		if b.smoke:
			draw_circle(b.pos, 5.0 + 9.0 * k, Color(0.45, 0.42, 0.4, 0.5 * (1.0 - k)))
		else:
			draw_circle(b.pos, 4.5 * (1.0 - k) + 0.5, Color(1.0, 0.8 - 0.5 * k, 0.25, 1.0 - k))


func _draw_score(size: Vector2) -> void:
	var top: float = _view.top
	_text(str(rules.score), Vector2(14, top + 34), 28)
	_text("ROOM %d" % rules.room.number, Vector2(14, top + 54), 14, Color(1, 1, 1, 0.75))
	var spare := rules.drones - (1 if rules.down <= 0.0 else 0)   # the one you're flying isn't a spare
	for i in mini(spare, 5):
		var t: Texture2D = _art.kestrel
		draw_texture_rect(t, Rect2(size.x - 100.0 - i * 28.0, top + 18, 26, 26 * t.get_height() / t.get_width()), false)
	if _note_age < 2.0:
		var alpha := clampf((2.0 - _note_age) * 3.0, 0.0, 1.0)
		var wide := _font.get_string_size(_note, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
		var at := Vector2((size.x - wide) / 2.0, top + 96.0)
		draw_rect(Rect2(at + Vector2(-12, -22), Vector2(wide + 24, 32)), Color(INK, 0.85 * alpha))
		_text(_note, at, 19, Color(1, 1, 1, alpha))


func _draw_thumbs(size: Vector2) -> void:
	for i in 2:
		var on: bool = not thumbs[i].is_empty()
		var from: Vector2 = thumbs[i][0] if on else Vector2(78.0 if i == 0 else size.x - 78.0, size.y - 62.0)
		draw_circle(from, 46.0, Color(INK, 0.3), true, -1, true)
		draw_arc(from, 46.0, 0, TAU, 56, Color(1, 1, 1, 0.7 if on else 0.4), 2.5, true)
		if on:
			draw_circle(thumbs[i][1], 19.0, Color(1, 1, 1, 0.8) if i == 0 else Color(HOT, 0.9), true, -1, true)
		else:
			_text(["FLY", "FIRE"][i], from + Vector2(-13 if i == 0 else -17, 6), 16, Color(1, 1, 1, 0.85))


func _text(t: String, at: Vector2, n: int, paint := Color.WHITE) -> void:
	draw_string_outline(_font, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, n, 5, Color(INK, 0.8 * paint.a))
	draw_string(_font, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, n, paint)
