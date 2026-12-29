extends Node2D
## Draws the map and everything on it. It only reads the world and never changes it.

const TILE := 480.0
const SCALE := 3.0             ## pictures are saved at 3 times their size, so they stay sharp on phones
const RED := Color("ff3b26")
const YELLOW := Color("ffd257")
const CYAN := Color("35d3d6")
const INK := Color("151d24")
const SHADE := Color(0.13, 0.08, 0.05, 0.32)
const WALLS: Array[Color] = [Color("8d9aa0"), Color("a56a45"), Color("76878a"), Color("9a8f7c")]
const NAMES := ["kestrel", "stinger", "hull", "turret", "thigh", "shin", "foot", "wreck", "repair"]

class Fx:
	var kind := ""
	var pos := Vector2.ZERO
	var vel := Vector2.ZERO
	var r := 0.0
	var life := 1.0
	var age := 0.0

var world: World
var size := Vector2(360, 780)
var top := 0.0                 ## how far down a phone's camera cutout reaches
var thumbs: Array = [[], []]   ## where each thumb came down and where it is now: moving, turning
var title := true
var playing := false
var calm := false
var cam := Vector2.ZERO        ## the map position of the screen's top left corner
var fx: Array[Fx] = []
var _art := {}
var _ground: Array[Texture2D] = []
var _map: Dictionary
var _shake := 0.0
var _hint := ""
var _hint_age := 99.0
var _font: Font = preload("res://fonts/ChakraPetch-Bold.ttf")
var _origin := Vector2.ZERO
var _spin := 0.0


func setup(map: Dictionary) -> void:
	_map = map
	for n: String in NAMES:
		_art[n] = load("res://art/sprites/%s.png" % n)
	for i in 16:
		_ground.append(load("res://art/ground/%02d.webp" % i))


## Go straight to your drone, at the start of a run.
func jump() -> void:
	cam = _goal()
	fx.clear()
	_shake = 0.0


## Show a hint, unless another one is still being read.
func tell(text: String) -> bool:
	if _hint_age < 4.5:
		return false
	_hint = text
	_hint_age = 0.0
	return true


func step(dt: float) -> void:
	cam = cam.lerp(_goal(), 1.0 - exp(-4.5 * dt))
	_shake *= 0.88
	_hint_age += dt
	for e in fx:
		e.age += dt
		e.pos += e.vel * dt
	fx = fx.filter(func(e: Fx) -> bool: return e.age < e.life)
	if world.you.hp == 1 and randf() < 0.3:
		_puff("smoke", world.you.pos, Vector2(randf() - 0.5, randf() - 0.5) * 20.0, 5.0, 0.6)


## Keep the drone a little above the middle, because thumbs cover the bottom, and look ahead of the nose.
func _goal() -> Vector2:
	var you := world.you
	var goal := you.pos + Vector2.UP.rotated(you.aim) * 46.0 + you.vel * 0.22 - Vector2(size.x / 2.0, size.y * 0.44)
	return Vector2(_keep(goal.x, -50.0, world.size.x - size.x + 50.0), _keep(goal.y, -120.0, world.size.y - size.y + 190.0))


func _keep(v: float, low: float, high: float) -> float:
	return clampf(v, low, high) if high > low else (low + high) / 2.0


# ---- Effects

func happened(kind: String, at: Vector2, big: float) -> void:
	match kind:
		"hit", "chip": _puff("spark", at, Vector2(randf() - 0.5, randf() - 0.5) * 140.0, 6.0, 0.15)
		"weak":
			for i in 3:
				_puff("ember", at, Vector2(randf() - 0.5, randf() - 0.5) * 240.0, 8.0, 0.25)
		"step": _puff("dust", at, Vector2.ZERO, 13.0, 0.5)
		"hurt":
			_puff("ring", at, Vector2.ZERO, 40.0, 0.3)
			_jolt(7.0)
		"repair": _puff("heal", at, Vector2.ZERO, 60.0, 0.5)
		"boom": _boom(at, big)


func _puff(kind: String, at: Vector2, vel: Vector2, r: float, life: float) -> void:
	var e := Fx.new()
	e.kind = kind
	e.pos = at
	e.vel = vel
	e.r = r
	e.life = life
	fx.append(e)


func _boom(at: Vector2, big: float) -> void:
	_puff("ring", at, Vector2.ZERO, 34.0 * big, 0.35)
	_jolt(3.0 * big)
	for i in ceili(9.0 * big):
		var v := Vector2.from_angle(randf() * TAU) * randf() * 70.0 * big
		_puff("smoke" if i % 3 else "fire", at, v, (5.0 + randf() * 9.0) * big, 0.4 + randf() * 0.6)
	for i in ceili(6.0 * big):
		_puff("ember", at, Vector2.from_angle(randf() * TAU) * 190.0, 6.0, 0.3)


func _jolt(n: float) -> void:
	if not calm:
		_shake = maxf(_shake, n)


# ---- Drawing

func _process(dt: float) -> void:
	if playing or title:
		_spin = fmod(_spin + dt * 47.0, TAU)
	queue_redraw()


func _draw() -> void:
	if world == null:
		return
	var look := cam
	if title:   # the map drifts by behind the title
		var t := 0.0 if calm else Time.get_ticks_msec() / 9000.0
		look = (world.size - size) / 2.0 + Vector2(cos(t), sin(t * 0.7)) * 320.0
	elif _shake > 0.3:
		look += Vector2(randf() - 0.5, randf() - 0.5) * _shake
	_origin = -look
	var sight := Rect2(look, size).grow(100.0)
	_plain()
	draw_rect(Rect2(look, size), INK)
	for i in _ground.size():
		var tile := Rect2(Vector2(i % 4, i / 4) * TILE, Vector2(TILE + 0.6, TILE + 0.6))
		if tile.intersects(sight):
			draw_texture_rect(_ground[i], tile, false)
	draw_rect(Rect2(Vector2.ZERO, world.size), Color(CYAN, 0.8), false, 3.0)
	for w in world.walls:
		if w.grow(60.0).intersects(sight):
			_draw_wall_shadow(w)
	for w in world.wrecks:
		_put("wreck", w.pos, w.ang)
	for at in world.repairs:
		var bob := 1.05 + 0.06 * sin(Time.get_ticks_msec() / 180.0)
		_put("repair", at + Vector2(7, 11), 0.0, SHADE, Vector2(bob, bob))
		_put("repair", at, 0.0, Color.WHITE, Vector2(bob, bob))
	for r in world.robots:
		if r.hp > 0 and sight.has_point(r.pos):
			_draw_robot(r)
	if not title:
		for c in world.crafts:
			if c.hp > 0:
				_put(c.type, c.pos + Vector2(26, 42), c.aim, SHADE, Vector2(0.92, 0.92))
		_draw_shots()
		for c in world.crafts:
			if c.hp > 0:
				_draw_craft(c)
	for i in world.walls.size():
		if world.walls[i].grow(60.0).intersects(sight):
			_draw_wall(i, look)
	_plain()
	for e in fx:
		_draw_fx(e)
	for r in world.robots:
		if r.hp > 0 and r.hp < Robot.HP:
			_bar(r.pos + Vector2(-32, -64), 64.0, float(r.hp) / Robot.HP)
	if title:
		return
	# From here on, places are measured on the screen
	draw_set_transform(Vector2.ZERO)
	if playing:
		_draw_arrows(look)
		_draw_thumbs()
		_draw_score()


func _plain() -> void:
	draw_set_transform(_origin)


func _put(pic: String, at: Vector2, ang := 0.0, tint := Color.WHITE, stretch := Vector2.ONE) -> void:
	var t: Texture2D = _art[pic]
	draw_set_transform(_origin + at, ang, stretch / SCALE)
	draw_texture(t, -t.get_size() / 2.0, Color(0, 0, 0, tint.a) if tint == SHADE else tint)


func _draw_craft(c: World.Craft) -> void:
	if c == world.you and c.safe > 0.0 and floori(c.safe * 12.0) % 2 != 0 and world.time > 1.6:
		return
	var lean := Vector2(1.0 - absf(c.bank) * 0.14, 1.0)
	var ang := c.aim + c.bank * 0.1
	_put(c.type, c.pos, ang, Color(3, 3, 3) if c.flash > 0.0 else Color.WHITE, lean)
	draw_set_transform(_origin + c.pos, ang, lean)
	for i: int in c.kind.rotors.size():
		var at := Vector2(c.kind.rotors[i][0], c.kind.rotors[i][1])
		var n: float = c.kind.rotors[i][2]
		draw_circle(at, n, Color(0.85, 0.95, 1.0, 0.16))
		var turn := _spin * (1.0 if i % 2 else -1.0) + i
		for k in 2:
			var blade := Vector2.from_angle(turn + k * PI / 2.0) * n
			draw_line(at - blade, at + blade, Color(0.1, 0.13, 0.16, 0.55), 1.8, true)
	if c.muzzle > 0.0:
		for side: float in c.kind.guns:
			draw_circle(Vector2(side, -c.kind.nose - 3.0), 5.0, Color("fff3b8"))


func _draw_robot(r: Robot) -> void:
	# The shadow of the body falls on the ground, away from the feet
	_put("hull", r.pos + Vector2(20, 32), r.heading, SHADE, Vector2(1.05, 1.05))
	for i in 4:
		var l := r.legs[i]
		var up := sin(l.swing * PI) if l.swing < 1.0 else 0.0
		_put("foot", l.foot + Vector2(3, 5) * (1.0 + up * 2.0), r.heading, SHADE)
		_put("foot", l.foot, r.heading, Color.WHITE, Vector2.ONE * (1.0 + up * 0.12))
	for i in 4:
		var foot := r.legs[i].foot
		var hip := r.pos + Robot.HIPS[i].rotated(r.heading)
		var out := (foot - r.pos).normalized()
		var knee := hip.lerp(foot, 0.52) + out * 12.0
		_limb("shin", foot, knee, 36.0)
		_limb("thigh", hip, knee, 34.0)
	var tint := Color(1.7, 1.7, 1.7) if r.flash > 0.0 else Color.WHITE
	_put("hull", r.pos, r.heading, tint)
	var heat := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 130.0)
	draw_set_transform(_origin + r.pos, r.heading)
	draw_circle(Vector2(0, 26), 15.0 + 3.0 * heat, Color(1.0, 0.62, 0.15, 0.16 + 0.12 * heat))
	if r.aiming > 0.0:
		_plain()
		var k := 1.0 - r.aiming / Robot.AIM_TIME
		for side: float in [-14.5, 14.5]:
			var from := r.pos + Vector2(side, -42).rotated(r.guns)
			draw_line(from, from + Vector2.UP.rotated(r.guns) * 330.0, Color(RED, 0.25 + 0.6 * k), 1.5 + 3.0 * k, true)
	_put("turret", r.pos + Vector2(4, 7), r.guns, SHADE)
	_put("turret", r.pos, r.guns, tint)


## Stretch a leg picture between two joints.
func _limb(pic: String, a: Vector2, b: Vector2, long: float) -> void:
	_put(pic, (a + b) / 2.0, (b - a).angle() - PI / 2.0, Color.WHITE, Vector2(1.0, maxf(0.35, a.distance_to(b) / long)))


func _draw_shots() -> void:
	_plain()
	for s in world.shots:
		if s.team == world.you.team:
			draw_line(s.pos, s.pos - s.vel * 0.022, Color("fff0a8"), 3.0)
		else:   # enemy fire is slow, round and bright, so that it can be dodged
			var r := 6.5 if s.by == "robot" else 5.5
			draw_circle(s.pos, r + 2.5, Color("5a0d0a"), true, -1, true)
			draw_circle(s.pos, r, RED, true, -1, true)
			draw_circle(s.pos, r * 0.5, Color("ffe3c0"), true, -1, true)


func _draw_wall_shadow(w: Rect2) -> void:
	_plain()
	var d := Vector2(24, 38) * (0.6 if w.get_area() < 7000.0 else 1.0)
	draw_colored_polygon(PackedVector2Array([w.position, Vector2(w.end.x, w.position.y), Vector2(w.end.x, w.position.y) + d, w.end + d, Vector2(w.position.x, w.end.y) + d, Vector2(w.position.x, w.end.y)]), SHADE)


## Buildings lean away from the middle of the screen, which makes them look tall.
func _draw_wall(i: int, look: Vector2) -> void:
	_plain()
	var w := world.walls[i]
	var low := w.get_area() < 7000.0   # small ones are shipping containers and tanks
	var middle := look + Vector2(size.x / 2.0, size.y * 0.44)
	var lean := ((w.get_center() - middle) * (0.07 if low else 0.13)).limit_length(22.0 if low else 44.0)
	var roof := Rect2(w.position + lean, w.size).grow(1.0 if low else 4.0)
	var paint: Color = [Color("c8612f"), Color("2f8f93"), Color("d0a33a")][i % 3] if low else WALLS[i % 4]
	var a := [w.position, Vector2(w.end.x, w.position.y), w.end, Vector2(w.position.x, w.end.y)]
	var b := [roof.position, Vector2(roof.end.x, roof.position.y), roof.end, Vector2(roof.position.x, roof.end.y)]
	for k in 4:
		var n := (k + 1) % 4
		var out := Vector2([0, 1, 0, -1][k], [-1, 0, 1, 0][k])
		if out.dot(lean) >= -0.5:   # this side faces away
			continue
		draw_colored_polygon(PackedVector2Array([a[k], a[n], b[n], b[k]]), paint.darkened(0.3 if k in [0, 3] else 0.5))
		if not low:
			for row in 3:
				var q := (row + 0.7) / 3.6
				draw_line(a[k].lerp(b[k], q).lerp(a[n].lerp(b[n], q), 0.07), a[n].lerp(b[n], q).lerp(a[k].lerp(b[k], q), 0.07), Color(1.0, 0.86, 0.55, 0.35), 1.5, true)
	draw_rect(roof, paint.lightened(0.22))
	draw_rect(roof.grow(-4.0), paint)
	var along := roof.size.x >= roof.size.y
	if low:
		for k in range(1, 6):
			var q := k / 6.0
			if along:
				draw_line(roof.position + Vector2(roof.size.x * q, 5), roof.position + Vector2(roof.size.x * q, roof.size.y - 5), paint.darkened(0.25), 3.0)
			else:
				draw_line(roof.position + Vector2(5, roof.size.y * q), roof.position + Vector2(roof.size.x - 5, roof.size.y * q), paint.darkened(0.25), 3.0)
	elif i % 2 == 0:   # a hangar with a ridge
		var half := roof.grow(-4.0)
		if along:
			half.size.y *= 0.5
		else:
			half.size.x *= 0.5
		draw_rect(half, paint.lightened(0.12))
		var lines := int((roof.size.x if along else roof.size.y) / 18.0)
		for k in range(1, lines):
			var q := float(k) / lines
			var p := roof.position + (Vector2(roof.size.x * q, 4) if along else Vector2(4, roof.size.y * q))
			draw_line(p, p + (Vector2(0, roof.size.y - 8) if along else Vector2(roof.size.x - 8, 0)), Color(0, 0, 0, 0.13), 1.5)
	else:   # a flat roof with vents and a hatch
		for unit: Rect2 in [Rect2(0.14, 0.16, 0.3, 0.22), Rect2(0.6, 0.6, 0.24, 0.24)]:
			var box := Rect2(roof.position + roof.size * unit.position, roof.size * unit.size)
			draw_rect(Rect2(box.position + Vector2(4, 6), box.size), Color(0, 0, 0, 0.28))
			draw_rect(box, Color("d3d6d4"))
			draw_circle(box.get_center(), minf(box.size.x, box.size.y) * 0.34, Color("4b565c"), true, -1, true)
		var stripe := Rect2(roof.position + roof.size * Vector2(0.56, 0.14), roof.size * Vector2(0.3, 0.2))
		draw_rect(stripe, Color("ff8a1f", 0.85), false, 3.0)
	draw_rect(roof, INK, false, 2.0)


func _draw_fx(e: Fx) -> void:
	var k := e.age / e.life
	var r := e.r * (0.6 + k)
	match e.kind:
		"ring": draw_arc(e.pos, e.r * (0.3 + k * 0.8), 0, TAU, 40, Color(1, 0.94, 0.78, 1.0 - k), 5.0 * (1.0 - k) + 0.1, true)
		"heal": draw_arc(e.pos, e.r * (0.3 + k * 0.8), 0, TAU, 40, Color(0.35, 1.0, 0.6, 1.0 - k), 7.0 * (1.0 - k) + 0.1, true)
		"spark": draw_line(e.pos, e.pos - e.vel * 0.04, Color(1, 0.84, 0.43, 1.0 - k), 2.0)
		"ember": draw_line(e.pos, e.pos - e.vel * 0.05, Color(1, 0.55, 0.1, 1.0 - k), 3.0)
		"fire": draw_circle(e.pos, r, Color(1, 0.75 - k * 0.5, 0.235, 1.0 - k), true, -1, true)
		"smoke": draw_circle(e.pos, r, Color(0.2, 0.18, 0.165, 0.55 * (1.0 - k)), true, -1, true)
		"dust": draw_circle(e.pos, e.r * (0.8 + k), Color(0.83, 0.72, 0.55, 0.35 * (1.0 - k)), true, -1, true)


func _bar(at: Vector2, wide: float, k: float) -> void:
	draw_rect(Rect2(at, Vector2(wide, 8)), Color(INK, 0.85))
	draw_rect(Rect2(at + Vector2(2, 2), Vector2(maxf(3.0, (wide - 4.0) * k), 4)), RED)


## Yellow arrows point to the robots that are left, and small red ones to enemy drones close by.
func _draw_arrows(look: Vector2) -> void:
	if world.won or world.lost:
		return
	var area := Rect2(26, top + 150.0, size.x - 52.0, size.y - top - 310.0)   # below the hints, above the thumbs
	var middle := area.get_center()
	var point := func(at: Vector2, n: float, col: Color) -> void:
		if Rect2(0, top + 40.0, size.x, size.y - top - 140.0).has_point(at - look):
			return
		var to := at - look - middle
		var k := minf(area.size.x / 2.0 / maxf(0.01, absf(to.x)), area.size.y / 2.0 / maxf(0.01, absf(to.y)))
		var tip := middle + to * k
		var way := to.normalized()
		var wing := way.orthogonal() * n * 0.62
		var shape := PackedVector2Array([tip + way * n * 0.8, tip - way * n * 0.8 + wing, tip - way * n * 0.4, tip - way * n * 0.8 - wing])
		draw_colored_polygon(shape, col)
		shape.append(shape[0])
		draw_polyline(shape, INK, 2.0, true)
	for r in world.robots:
		if r.hp > 0:
			point.call(r.pos, 22.0, YELLOW)
	for at in world.repairs:
		point.call(at, 16.0, Color("6ff0a0"))
	for c in world.crafts:
		if c.team != world.you.team and c.pos.distance_to(world.you.pos) < 620.0:
			point.call(c.pos, 11.0, RED)


func _draw_thumbs() -> void:
	if world.won or world.lost:
		return
	for i in 2:
		var on: bool = not thumbs[i].is_empty()
		var from: Vector2 = thumbs[i][0] if on else Vector2(78.0 if i == 0 else size.x - 78.0, size.y - 92.0)
		draw_circle(from, 48.0, Color(INK, 0.36 if on else 0.26), true, -1, true)
		draw_arc(from, 48.0, 0, TAU, 56, Color(1, 1, 1, 0.75 if on else 0.45), 2.5, true)
		if on:
			draw_circle(thumbs[i][1], 21.0, Color(1, 1, 1, 0.8), true, -1, true)
		else:
			_text(["FLY", "AIM"][i], from + Vector2(0, 6), 16, 0.85)


func _draw_score() -> void:
	var you := world.you
	for i: int in you.kind.hp:
		var at := Vector2(16 + i * 25, top + 20)
		draw_rect(Rect2(at, Vector2(21, 14)), Color(INK, 0.8))
		if i < you.hp:
			draw_rect(Rect2(at + Vector2(2, 2), Vector2(17, 10)), RED if you.hp == 1 else CYAN)
	_text("War robots left: %d" % world.robots_left(), Vector2(16, top + 56), 15, 1.0, HORIZONTAL_ALIGNMENT_LEFT)
	if _hint_age < 4.5:
		var alpha := clampf(minf(_hint_age * 5.0, (4.5 - _hint_age) * 2.0), 0.0, 1.0)
		var wide := minf(size.x - 40.0, 330.0)
		var tall := _font.get_multiline_string_size(_hint, HORIZONTAL_ALIGNMENT_CENTER, wide - 20.0, 16).y
		var box := Rect2((size.x - wide) / 2.0, top + 74.0, wide, tall + 16.0)
		draw_rect(box, Color(INK, 0.8 * alpha))
		draw_multiline_string(_font, box.position + Vector2(10, 8.0 + _font.get_ascent(16)), _hint, HORIZONTAL_ALIGNMENT_CENTER, wide - 20.0, 16, -1, Color(1, 1, 1, alpha))


func _text(t: String, at: Vector2, n: int, alpha := 1.0, side := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	if side == HORIZONTAL_ALIGNMENT_CENTER:
		at.x -= _font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, n).x / 2.0
	draw_string_outline(_font, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, n, 5, Color(INK, 0.8 * alpha))
	draw_string(_font, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, n, Color(1, 1, 1, alpha))
