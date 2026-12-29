extends Node2D
## Face-off, the first version of Arena mode, stands on its own: this file handles its touches, pages and drawing,
## rules.gd its rules and pilot.gd its computer pilot. The rest of the game only knows how to open it. The README
## says how to take it out.

signal closed

const Rules := preload("res://scripts/faceoff/rules.gd")
const Flyer := preload("res://scripts/faceoff/pilot.gd")
const SAVE := "user://faceoff.cfg"
const TICK := 1.0 / 60.0
const THUMB := 46.0
const BIG := 0.78              ## how large the drones are drawn
const LAST := 15.0             ## the clock blinks for the last seconds
const HOT := Color("ff8a1f")
const CYAN := Color("35d3d6")
const RED := Color("ff6a4d")
const INK := Color("151d24")
const FLOOR := Color("1e2b36")
const SKY := Color("275069")

enum Page { NONE, SETUP, PLAY, PAUSED, OVER }

var page := Page.NONE
var rules: Rules
var pilot: Flyer
var game := 0                  ## which of Rules.GAMES is picked
var field := "Blocks"
var skies := "Clouds"
var level := "Regular"
var records := {}              ## {game: [won, lost, even]}
var fly := []                  ## where the left thumb came down and where it is now
var _fingers := [-1, -1]
var _want := Vector2.ZERO
var _held := false
var _tapped := false           ## a tap fires even if it was shorter than a frame
var _screens: CanvasLayer
var _sound: Node
var _view: Node2D
var _pause: Button
var _picks := {}               ## the words between the arrows on the first page
var _about: Label
var _record: Label
var _title: Label
var _score: Label
var _result: Label
var _spin := 0.0
var _shake := 0.0
var _flash := [0.0, 0.0]       ## each score lights up when it goes up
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
	for n: String in ["kestrel", "viper"]:
		_art[n] = load("res://art/sprites/%s.png" % n)
	var cfg := ConfigFile.new()
	if cfg.load(SAVE) == OK:
		game = clampi(cfg.get_value("picked", "game", 0), 0, Rules.GAMES.size() - 1)
		field = _known(cfg.get_value("picked", "field", field), Rules.FIELDS, field)
		skies = _known(cfg.get_value("picked", "skies", skies), Rules.SKIES, skies)
		level = _known(cfg.get_value("picked", "level", level), Flyer.LEVELS, level)
		for g in Rules.GAMES:
			records[g.id] = cfg.get_value("records", g.id, [0, 0, 0])
	_build()
	visible = false


func _known(value: String, list: Dictionary, otherwise: String) -> String:
	return value if list.has(value) else otherwise


func _build() -> void:
	var s := _screens
	var box: VBoxContainer = s._page("faceoff_setup")
	box.add_theme_constant_override("separation", 10)
	box.add_child(s._label("Face-off", 40))
	box.add_child(s._label("Two sides, two minutes. The most hits wins.", 16, s.PLAIN))
	_pick(box, "game", 24)
	_about = s._label("", 15, s.PLAIN)
	_about.custom_minimum_size.y = 62
	box.add_child(_about)
	_pick(box, "field", 18)
	_pick(box, "level", 18)
	_record = s._label("", 14)
	_record.add_theme_color_override("font_color", HOT)
	box.add_child(_record)
	box.add_child(s._button("Start", start))
	box.add_child(s._label("Left thumb flies, right thumb fires. You shoot where the nose points, one shell at a time. Push the left thumb a little to turn without moving." if OS.has_feature("mobile")
			else "Arrow keys fly and Space fires. You shoot where the nose points, one shell at a time. Hold Shift to turn without moving.", 14, s.PLAIN))
	box.add_child(s._button("Quit to title", close, false))
	box = s._page("faceoff_paused")
	box.add_child(s._label("Paused", 34))
	box.add_child(s._button("Resume", _show.bind(Page.PLAY)))
	box.add_child(s._button("Start over", start, false))
	box.add_child(s._button("Change game", open, false))
	box.add_child(s._button("Quit to title", close, false))
	box = s._page("faceoff_over")
	_title = s._label("", 34)
	box.add_child(_title)
	_score = s._label("", 52)
	_score.add_theme_color_override("font_color", HOT)
	box.add_child(_score)
	_result = s._label("", 17, s.PLAIN)
	box.add_child(_result)
	box.add_child(s._button("Rematch", start))
	box.add_child(s._button("Change game", open, false))
	box.add_child(s._button("Quit to title", close, false))
	_pause = s._button("II", _show.bind(Page.PAUSED), false)
	_pause.custom_minimum_size = Vector2(48, 48)
	_pause.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_pause.visible = false
	s.add_child(_pause)


## One choice, with an arrow on each side to go through what there is
func _pick(box: VBoxContainer, what: String, size: int) -> void:
	var row := HBoxContainer.new()
	box.add_child(row)
	var words: Label = _screens._label("", size)
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	for way: int in [-1, 1]:
		var b: Button = _screens._button("<" if way < 0 else ">", _change.bind(what, way), false)
		b.custom_minimum_size.x = 48
		row.add_child(b)
		if way < 0:
			row.add_child(words)
	_picks[what] = words


func _change(what: String, way: int) -> void:
	match what:
		"game": game = posmod(game + way, Rules.GAMES.size())
		"level": level = _next(Flyer.LEVELS.keys(), level, way)
		"field":
			if _in_sky():
				skies = _next(Rules.SKIES.keys(), skies, way)
			else:
				field = _next(Rules.FIELDS.keys(), field, way)
	_fill()


func _next(list: Array, now: String, way: int) -> String:
	return list[posmod(list.find(now) + way, list.size())]


func _in_sky() -> bool:
	return Rules.GAMES[game].has("sky")


func _fill() -> void:
	var g := Rules.GAMES[game]
	_picks.game.text = g.name
	_picks.field.text = "Sky: " + skies if _in_sky() else "Field: " + field
	_picks.level.text = "Pilot: " + level
	_about.text = g.about
	var r: Array = records.get(g.id, [0, 0, 0])
	_record.text = "Won %d, lost %d, even %d" % r if r != [0, 0, 0] else "Not played yet"
	_make()


## Come here from the title.
func open() -> void:
	visible = true
	_view.visible = false
	_fill()
	_show(Page.SETUP)


func close() -> void:
	_show(Page.NONE)
	visible = false
	_view.visible = true
	closed.emit()


func start(random_seed := 0) -> void:
	_make(random_seed)
	_save()
	_show(Page.PLAY)


func _make(random_seed := 0) -> void:
	rules = Rules.new(Rules.GAMES[game].id, skies if _in_sky() else field, random_seed)
	rules.event.connect(_on_event)
	pilot = Flyer.new(level)
	_bits.clear()
	_shake = 0.0
	_flash = [0.0, 0.0]


func _show(p: Page) -> void:
	page = p
	_lift(0)
	_lift(1)
	_tapped = false
	_pause.visible = p == Page.PLAY
	if p != Page.PLAY:
		_sound.rotor(false)
	if p != Page.NONE:
		_screens.open(["", "faceoff_setup", "", "faceoff_paused", "faceoff_over"][p])


func _physics_process(_dt: float) -> void:
	if page != Page.PLAY:
		return
	_shake *= 0.88
	for i in 2:
		_flash[i] = maxf(0.0, _flash[i] - TICK)
	for b in _bits:
		b.age += TICK
		b.pos += b.vel * TICK
	_bits = _bits.filter(func(b: Dictionary) -> bool: return b.age < b.life)
	_controls()
	pilot.think(rules, rules.foe, TICK)
	rules.step(TICK)
	for c: Rules.Craft in [rules.you, rules.foe]:
		for s in c.shells:
			_bits.append({"pos": s.pos, "vel": Vector2.ZERO, "age": 0.0, "life": 0.28, "kind": "trail", "paint": _paint(c)})
	_sound.rotor(rules.you.stir <= 0.0, rules.you.vel.length() / 125.0)
	if rules.over:
		_finish()


func _controls() -> void:
	var held := func(a: Key, b: Key) -> float:
		return 1.0 if Input.is_physical_key_pressed(a) or Input.is_physical_key_pressed(b) else 0.0
	var way := Vector2(held.call(KEY_RIGHT, KEY_D) - held.call(KEY_LEFT, KEY_A), held.call(KEY_DOWN, KEY_S) - held.call(KEY_UP, KEY_W)).normalized()
	if Input.is_physical_key_pressed(KEY_SHIFT):
		way *= Rules.SLOW
	rules.you.want = way if way != Vector2.ZERO else _want
	rules.you.trigger = _held or _tapped or Input.is_physical_key_pressed(KEY_SPACE)
	_tapped = false


func _finish() -> void:
	var a := rules.you.score
	var b := rules.foe.score
	_title.text = "You win!" if a > b else ("Red wins" if b > a else "All even")
	_score.text = "%d – %d" % [a, b]
	_result.text = "%s, %s\nagainst the %s pilot" % [rules.game.name, rules.field, level]
	var r: Array = records.get(rules.game.id, [0, 0, 0])
	records[rules.game.id] = [r[0] + int(a > b), r[1] + int(b > a), r[2] + int(a == b)]
	_save()
	_sound.play("good" if a >= b else "bigboom")
	_show(Page.OVER)


func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("picked", "game", game)
	cfg.set_value("picked", "field", field)
	cfg.set_value("picked", "skies", skies)
	cfg.set_value("picked", "level", level)
	for id: String in records:
		cfg.set_value("records", id, records[id])
	cfg.save(SAVE)


func _on_event(kind: String, at: Vector2) -> void:
	match kind:
		"fire": _sound.play("cannon")
		"bounce":
			_sound.play("weak", 0.2)
			_burst(at, 4, 70.0, 0.22)
		"chip":
			_sound.play("hit", 0.4)
			_burst(at, 6, 90.0, 0.25)
		"bump": _sound.play("step", 0.4)
		"scored", "struck":
			_sound.play("boom")
			_burst(at, 24, 170.0, 0.6)
			_flash[0 if kind == "scored" else 1] = 1.0
			if not _view.calm:
				_shake = 5.0 if kind == "scored" else 9.0
			if kind == "struck":
				Input.vibrate_handheld(80)


func _burst(at: Vector2, n: int, speed: float, life: float) -> void:
	for i in n:
		_bits.append({"pos": at, "vel": Vector2.from_angle(randf() * TAU) * randf() * speed, "age": 0.0, "life": life * randf_range(0.5, 1.0), "kind": "smoke" if i % 3 == 0 else "spark"})


# ---- Thumbs and keys

func _unhandled_input(event: InputEvent) -> void:
	if page == Page.NONE:
		return
	if event is InputEventScreenTouch:
		if event.pressed and page == Page.PLAY:
			var side := 0 if event.position.x < _view.size.x / 2.0 else 1
			if _fingers[side] == -1:
				_fingers[side] = event.index
				if side == 0:
					fly = [event.position, event.position]
				else:
					_held = true
					_tapped = true
		elif not event.pressed:
			_lift(_fingers.find(event.index))
	elif event is InputEventScreenDrag and page == Page.PLAY and event.index == _fingers[0]:
		var from: Vector2 = fly[0]
		var way: Vector2 = (event.position - from) / THUMB
		if way.length() > 1.0:   # the stick follows a thumb that slides too far
			from = event.position - way.normalized() * THUMB
			way = way.normalized()
		fly = [from, event.position]
		_want = way if way.length() > 0.15 else Vector2.ZERO
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode in [KEY_P, KEY_ESCAPE]:
		_back()


func _lift(side: int) -> void:
	if side < 0:
		return
	_fingers[side] = -1
	if side == 0:
		fly = []
		_want = Vector2.ZERO
	else:
		_held = false


func _back() -> void:
	match page:
		Page.PLAY: _show(Page.PAUSED)
		Page.PAUSED: _show(Page.PLAY)
		Page.OVER: open()
		Page.SETUP: close()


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
	# The whole field is always in sight, between the score and the thumbs.
	var size: Vector2 = _view.size
	var top: float = _view.top + 64.0
	var space := Vector2(size.x - 16.0, size.y - top - 118.0)
	_zoom = minf(space.x / (Rules.SIZE.x + 12.0), space.y / (Rules.SIZE.y + 12.0))
	_corner = Vector2((size.x - Rules.SIZE.x * _zoom) / 2.0, top + 6.0 * _zoom)
	var home := Rect2(_corner, Rules.SIZE * _zoom)
	if _shake > 0.3:
		_corner += Vector2(randf() - 0.5, randf() - 0.5) * _shake
	draw_rect(Rect2(Vector2.ZERO, size), INK)
	_flat()
	_draw_field()
	_draw_bits("trail")
	for c: Rules.Craft in [rules.foe, rules.you]:
		for i in c.ships.size():
			_draw_craft(c, i)
	for c: Rules.Craft in [rules.foe, rules.you]:
		for s in c.shells:
			_draw_shell(s, c)
	_draw_clouds()
	_draw_bits("")
	# Whatever flies over the edge is hidden behind a frame
	draw_set_transform(Vector2.ZERO)
	draw_rect(Rect2(0, 0, size.x, home.position.y), INK)
	draw_rect(Rect2(0, home.end.y, size.x, size.y - home.end.y), INK)
	draw_rect(Rect2(0, 0, home.position.x, size.y), INK)
	draw_rect(Rect2(home.end.x, 0, size.x - home.end.x, size.y), INK)
	if rules.sky:
		draw_rect(home.grow(1.0), Color(1, 1, 1, 0.25), false, 1.0)
	else:
		draw_rect(home.grow(4.0), Color(CYAN, 0.15), false, 8.0)
		draw_rect(home.grow(1.5), CYAN, false, 2.5)
	_draw_score(size)
	if page == Page.PLAY:
		_draw_thumbs(size)


func _flat() -> void:
	draw_set_transform(_corner, 0.0, Vector2.ONE * _zoom)


func _paint(c: Rules.Craft) -> Color:
	return CYAN if c == rules.you else RED


func _draw_field() -> void:
	draw_rect(Rect2(Vector2.ZERO, Rules.SIZE), SKY if rules.sky else FLOOR)
	if rules.sky:   # fields far below
		for i in 14:
			var at := Vector2(fposmod(i * 187.0, Rules.SIZE.x), fposmod(i * 271.0, Rules.SIZE.y))
			draw_rect(Rect2(at, Vector2(70 + i % 3 * 26, 46 + i % 4 * 18)), Color(0.55, 0.8, 0.6, 0.05 + 0.02 * (i % 3)))
		return
	for x in range(2, Rules.COLS, 2):
		draw_line(Vector2(x * Rules.CELL, 0), Vector2(x * Rules.CELL, Rules.SIZE.y), Color(1, 1, 1, 0.035), 2.0)
	for y in range(2, Rules.ROWS, 2):
		draw_line(Vector2(0, y * Rules.CELL), Vector2(Rules.SIZE.x, y * Rules.CELL), Color(1, 1, 1, 0.035), 2.0)
	for b in rules.blocks:
		draw_rect(Rect2(b.position + Vector2(7, 11), b.size), Color(0, 0, 0, 0.3))
	for b in rules.blocks:
		draw_rect(b.grow(2.5), CYAN)
	for b in rules.blocks:
		draw_rect(b, Color("2c4352"))


func _draw_craft(c: Rules.Craft, i: int) -> void:
	var yours := c == rules.you
	var see := 1.0
	if rules.game.has("ghost") and page != Page.OVER:   # it fades out after it was seen
		see = 1.0 if c.stir > 0.0 or rules.ready > 0.0 else clampf(c.seen / 0.25, 0.0, 1.0)
		if yours:
			see = maxf(see, 0.3)
	if see <= 0.0:
		return
	if c.safe > 0.0 and fmod(c.safe, 0.2) > 0.1:
		see *= 0.35
	var at := rules.ship(c, i)
	for x: float in [-Rules.SIZE.x, 0.0, Rules.SIZE.x] if rules.sky else [0.0]:   # near an edge, half of it is on the other side
		for y: float in [-Rules.SIZE.y, 0.0, Rules.SIZE.y] if rules.sky else [0.0]:
			var place := at + Vector2(x, y)
			if Rect2(Vector2.ZERO, Rules.SIZE).grow(45.0).has_point(place):
				_draw_drone(place, c.ang + PI / 2.0, "kestrel" if yours else "viper", see)
	_flat()


func _draw_drone(at: Vector2, ang: float, kind: String, see: float) -> void:
	var t: Texture2D = _art[kind]
	var down := Vector2(14, 24) if rules.sky else Vector2(7, 11)
	draw_set_transform(_corner + (at + down) * _zoom, ang, Vector2.ONE * BIG * _zoom / 3.0)
	draw_texture(t, -t.get_size() / 2.0, Color(0, 0, 0, 0.32 * see))
	draw_set_transform(_corner + at * _zoom, ang, Vector2.ONE * BIG * _zoom / 3.0)
	draw_texture(t, -t.get_size() / 2.0, Color(1, 1, 1, see))
	draw_set_transform(_corner + at * _zoom, ang, Vector2.ONE * BIG * _zoom)
	var rotors: Array = Drones.KINDS[kind].rotors
	for i in rotors.size():
		var hub := Vector2(rotors[i][0], rotors[i][1])
		draw_circle(hub, rotors[i][2], Color(0.85, 0.95, 1.0, 0.16 * see))
		for k in 2:
			var blade: Vector2 = Vector2.from_angle(_spin * (1.0 if i % 2 else -1.0) + i + k * PI / 2.0) * rotors[i][2]
			draw_line(hub - blade, hub + blade, Color(0.1, 0.13, 0.16, 0.55 * see), 1.8, true)


func _draw_shell(s: Rules.Shell, c: Rules.Craft) -> void:
	var paint := _paint(c)
	if not rules.live(s):   # it doesn't count yet
		draw_arc(s.pos, 5.5, 0, TAU, 20, Color(paint, 0.9), 2.0, true)
		return
	draw_circle(s.pos, 11.0, Color(paint, 0.22), true, -1, true)
	draw_circle(s.pos, 6.0, paint, true, -1, true)
	draw_circle(s.pos, 3.0, Color.WHITE, true, -1, true)


## Clouds hide both sides, but you can just make out your own drones.
func _draw_clouds() -> void:
	for o in rules.clouds:
		draw_circle(Vector2(o.x + 16, o.y + 28), o.z, Color(0, 0, 0, 0.1), true, -1, true)
	for o in rules.clouds:
		draw_circle(Vector2(o.x, o.y), o.z + 4.0, Color("c4d5de"), true, -1, true)
	for o in rules.clouds:
		draw_circle(Vector2(o.x - 4, o.y - 5), o.z - 4.0, Color("e9f1f5"), true, -1, true)
	if rules.sky:
		for i in rules.you.ships.size():
			if rules.hidden(rules.you, i):
				var at := rules.ship(rules.you, i)
				var nose := Vector2.from_angle(rules.you.ang)
				draw_arc(at, 15.0, 0, TAU, 28, Color(CYAN.darkened(0.35), 0.55), 2.5, true)
				draw_line(at + nose * 15.0, at + nose * 24.0, Color(CYAN.darkened(0.35), 0.55), 2.5, true)


func _draw_bits(only: String) -> void:
	_flat()
	for b in _bits:
		var k: float = b.age / b.life
		if (b.kind == "trail") != (only == "trail"):
			continue
		match b.kind:
			"trail": draw_circle(b.pos, 4.0 * (1.0 - k), Color(b.paint, 0.4 * (1.0 - k)))
			"smoke": draw_circle(b.pos, 5.0 + 9.0 * k, Color(0.45, 0.42, 0.4, 0.5 * (1.0 - k)))
			"spark": draw_circle(b.pos, 4.5 * (1.0 - k) + 0.5, Color(1.0, 0.8 - 0.5 * k, 0.25, 1.0 - k))


func _draw_score(size: Vector2) -> void:
	var top: float = _view.top
	for i in 2:
		var c: Rules.Craft = [rules.you, rules.foe][i]
		var x := 14.0 if i == 0 else size.x - 148.0
		var paint := _paint(c)
		_text(["YOU", "RED"][i], Vector2(x, top + 20), 13, paint)
		_text(str(c.score), Vector2(x, top + 50), 32, paint.lerp(Color.WHITE, _flash[i]))
	var secs := ceili(rules.left)
	if rules.left > LAST or fmod(rules.left, 0.5) < 0.32 or page != Page.PLAY:
		_middle("%d:%02d" % [secs / 60, secs % 60], Vector2((size.x - 42.0) / 2.0, top + 42), 26, Color.WHITE if rules.left > LAST else HOT)
	if page == Page.PLAY and rules.ready > 0.0:
		_middle(rules.game.name, Vector2(size.x / 2.0, _corner.y + Rules.SIZE.y * _zoom * 0.5 - 4.0), 34)
		_middle("Get ready", Vector2(size.x / 2.0, _corner.y + Rules.SIZE.y * _zoom * 0.5 + 24.0), 18, HOT)


func _draw_thumbs(size: Vector2) -> void:
	var on := not fly.is_empty()
	var from: Vector2 = fly[0] if on else Vector2(78.0, size.y - 62.0)
	draw_circle(from, THUMB, Color(INK, 0.3), true, -1, true)
	draw_arc(from, THUMB, 0, TAU, 56, Color(1, 1, 1, 0.7 if on else 0.4), 2.5, true)
	draw_arc(from, THUMB * Rules.SLOW, 0, TAU, 40, Color(1, 1, 1, 0.25), 1.5, true)
	if on:
		draw_circle(from + _want * 30.0, 19.0, Color(1, 1, 1, 0.8), true, -1, true)
	else:
		_middle("FLY", from + Vector2(0, 6), 16, Color(1, 1, 1, 0.85))
	# The button is bright when there's a shell to fire
	var at := Vector2(size.x - 78.0, size.y - 62.0)
	var loaded := rules.can_fire(rules.you)
	draw_circle(at, THUMB - (4.0 if _held else 0.0), HOT if loaded else Color(INK, 0.3), true, -1, true)
	draw_arc(at, THUMB, 0, TAU, 56, Color(HOT, 1.0 if loaded else 0.5), 2.5, true)
	_middle("FIRE", at + Vector2(0, 6), 16, INK if loaded else Color(1, 1, 1, 0.5), not loaded)


func _middle(t: String, at: Vector2, n: int, paint := Color.WHITE, edge := true) -> void:
	_text(t, at - Vector2(_font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, n).x / 2.0, 0), n, paint, edge)


func _text(t: String, at: Vector2, n: int, paint := Color.WHITE, edge := true) -> void:
	if edge:
		draw_string_outline(_font, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, n, 5, Color(INK, 0.8 * paint.a))
	draw_string(_font, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, n, paint)
