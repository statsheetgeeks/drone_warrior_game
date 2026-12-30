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
const NAMES := ["kestrel", "stinger", "hull", "turret", "thigh", "shin", "foot", "wreck", "repair", "gnat", "bulwark", "mantis", "longbow", "viper", "tree",
	"midge", "hive", "buckler", "mender", "nymph", "sower", "dart", "hound", "adder", "cobra", "boa", "mine", "overseer", "hips", "claw", "tusk", "dozer", "scuttler", "scuttler_gun", "broadside", "thumper", "thumper_gun", "hailstorm", "hailstorm_gun",
	"mite", "assembler", "assembler_gun", "lancer", "lancer_gun", "warlord", "warlord_gun", "pine", "gunpost", "gunpost_gun", "worker"]
const TOWERS: Array[Color] = [Color("7f93a6"), Color("a4785c"), Color("66808a"), Color("8f8896")]
const ROOFS: Array[Color] = [Color("a8503c"), Color("55708a"), Color("7a5a48"), Color("5f7d5a")]
## The time of day in a level is a color laid over the whole map.
const LIGHT := {"dusk": Color(0.85, 0.3, 0.12, 0.17), "dawn": Color(1.0, 0.62, 0.7, 0.14), "storm": Color(0.12, 0.2, 0.24, 0.3), "night": Color(0.03, 0.05, 0.2, 0.42)}
const CARS: Array[Color] = [Color("d8443a"), Color("3d7fc4"), Color("e9e4d8"), Color("e0a52c")]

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
var zoom := 1.0                ## duels are seen from a little higher up
var banner := ""               ## big words in the middle of the screen, and smaller ones below
var banner_small := ""
var duel: Duel                 ## the battle being fought, or null in the story
var cam := Vector2.ZERO        ## the map position of the screen's top left corner
var fx: Array[Fx] = []
var _art := {}
var _ground: Array[Texture2D] = []
var _neon := CYAN              ## the color of the walls in the Grid
var _map: Dictionary
var _shake := 0.0
var _hint := ""
var _hint_age := 99.0
var _font: Font = preload("res://fonts/ChakraPetch-Bold.ttf")
var _origin := Vector2.ZERO
var _spin := 0.0
var _rustle := 0.0


func setup(map: Dictionary) -> void:
	_map = map
	if _art.is_empty():
		for n: String in NAMES:
			_art[n] = load("res://art/sprites/%s.png" % n)
	_ground.clear()
	_neon = Color(map.get("neon", "35d3d6"))
	if map.has("waves"):
		_ground.append(load("res://art/levels/%s.webp" % map.id))
		zoom = 0.8
	elif map.get("duel", false):
		_ground.append(load("res://art/arenas/%s.webp" % map.id))
		zoom = 0.8
	else:
		for i in 16:
			_ground.append(load("res://art/ground/%02d.webp" % i))
		zoom = 1.0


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
	if world.duel:
		_step_rustle(dt)
	if world.you.hp > 0 and world.you.hp <= (25 if world.duel else 1) and randf() < 0.3:
		_puff("smoke", world.you.pos, Vector2(randf() - 0.5, randf() - 0.5) * 20.0, 5.0, 0.6)


## Keep the drone a little above the middle, because thumbs cover the bottom, and look ahead of the nose.
func _goal() -> Vector2:
	var you := world.you
	var goal := you.pos + Vector2.UP.rotated(you.aim) * 46.0 + you.vel * 0.22 - Vector2(size.x / 2.0, size.y * 0.44) / zoom
	var seen := size / zoom
	return Vector2(_keep(goal.x, -50.0, world.size.x - seen.x + 50.0), _keep(goal.y, -120.0, world.size.y - seen.y + 190.0))


## Leaves and steam stir where a hidden drone flies fast, so that you can guess where it is.
func _step_rustle(dt: float) -> void:
	_rustle -= dt
	if _rustle > 0.0:
		return
	_rustle = 0.35
	for c in world.crafts:
		if c != world.you and world.hidden(c) and c.vel.length() > 70.0:
			_puff("dust", c.pos, Vector2(randf() - 0.5, randf() - 0.5) * 30.0, 13.0, 0.7)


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
			_puff("ring", at, Vector2.ZERO, 20.0 + 20.0 * big, 0.3)
			_jolt(7.0 * big)
		"repair": _puff("heal", at, Vector2.ZERO, 60.0, 0.5)
		"boom": _boom(at, big)
		"smash":
			for i in 10:
				_puff("dust" if i % 2 else "ember", at + Vector2(randf() - 0.5, randf() - 0.5) * 40.0 * big, Vector2(randf() - 0.5, randf() - 0.5) * 160.0, 9.0 * big, 0.5)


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
		look = (world.size - size / zoom) / 2.0 + Vector2(cos(t), sin(t * 0.7)) * 320.0
	elif _shake > 0.3:
		look += Vector2(randf() - 0.5, randf() - 0.5) * _shake
	_origin = -look
	var sight := Rect2(look, size / zoom).grow(100.0)
	_plain()
	draw_rect(Rect2(look, size / zoom), INK)
	for i in _ground.size():
		var tile := Rect2(Vector2(i % 4, i / 4) * TILE, Vector2(TILE + 0.6, TILE + 0.6))
		if world.duel:   # an arena is one picture
			tile = Rect2(Vector2.ZERO, world.size)
		if tile.intersects(sight):
			draw_texture_rect(_ground[i], tile, false)
	draw_rect(Rect2(Vector2.ZERO, world.size), Color(CYAN, 0.8), false, 3.0)
	for i in world.walls.size():
		if world.walls[i].grow(60.0).intersects(sight):
			_draw_wall_shadow(world.walls[i], world.blocks[i].look)
	for g in world.gates:
		_draw_gate(g)
	for w in world.wrecks:
		_put("wreck", w.pos, w.ang, Color.WHITE, Vector2.ONE * w.get("size", 1.0))
	for m in world.mines:
		_put("mine", m.pos + Vector2(3, 5), 0.0, SHADE)
		_put("mine", m.pos, 0.0, Color(1, 1, 1, clampf(m.age * 3.0, 0.3, 1.0)))
	for at in world.repairs:
		var bob := 1.05 + 0.06 * sin(Time.get_ticks_msec() / 180.0)
		_put("repair", at + Vector2(7, 11), 0.0, SHADE, Vector2(bob, bob))
		_put("repair", at, 0.0, Color.WHITE, Vector2(bob, bob))
	for r in world.robots:
		if r.hp > 0 and sight.has_point(r.pos) and _robot_shown(r):
			if r is Walker:
				_draw_walker(r)
			elif r is Machine:
				_draw_machine(r)
			else:
				_draw_robot(r)
	if world.siege and world.siege.builder and not world.siege.builder.going and world.siege.builder.done > 0.0:
		var b := world.siege.builder
		var at := world.siege.turrets[b.which].post
		_put("gunpost", at, PI, Color(1, 1, 1, 0.25 + 0.6 * b.done))
		if b.done > 0.5:
			_put("gunpost_gun", at, PI, Color(1, 1, 1, b.done * 1.4 - 0.7))
		if playing and randf() < 0.2:
			_puff("spark", at.lerp(b.pos, 0.4) + Vector2(randf() - 0.5, randf() - 0.5) * 16.0, Vector2(randf() - 0.5, randf() - 0.5) * 140.0, 6.0, 0.2)
	if not title:
		for c in world.crafts:
			if c.hp > 0 and _shown(c):
				_put(c.type, c.pos + Vector2(26, 42), c.aim, SHADE, Vector2(0.92, 0.92))
		_draw_shots()
		for c in world.crafts:
			if c.hp > 0 and _shown(c):
				if c.charge > 0.0:
					_draw_beam(c)
				if c.rush:
					_draw_rush(c)
				if c.mending:
					_draw_mending(c)
				if c.shield > 0.0:
					_draw_shield(c)
				_draw_craft(c)
	for i in world.walls.size():
		if world.walls[i].grow(60.0).intersects(sight):
			_draw_block(i, look)
	for v in world.covers:
		if Rect2(v.pos, Vector2.ZERO).grow(v.r * 1.3).intersects(sight):
			_draw_cover(v, look)
	_plain()
	for m in world.mines:   # the lights shine through the leaves, so that no mine is unfair
		if m.age > World.MINE_ARM and fmod(m.age, 0.7) < 0.35:
			draw_circle(m.pos, 9.0, Color(RED, 0.35), true, -1, true)
			draw_circle(m.pos, 3.5, Color("ffb09a"), true, -1, true)
	for l in world.lobs:
		_draw_lob(l)
	if _map.has("light"):
		draw_rect(Rect2(look, size / zoom), LIGHT[_map.light])
	for e in fx:
		_draw_fx(e)
	for r in world.robots:
		if r.hp > 0 and r.hp < r.full and r not in world.bosses and _robot_shown(r):
			_bar(r.pos + Vector2(-32, -64 * r.size), 64.0, float(r.hp) / r.full)
	if world.level and not title:
		for c in world.crafts:
			if c != world.you and c not in world.bosses and c.hp > 0 and c.hp < c.full and _shown(c):
				_bar(c.pos + Vector2(-20, -c.kind.r - 24.0), 40.0, float(c.hp) / c.full)
	if world.siege and world.siege.builder and not world.siege.builder.going and world.siege.builder.done > 0.0:
		var at := world.siege.turrets[world.siege.builder.which].post
		draw_rect(Rect2(at + Vector2(-34, 36), Vector2(68, 9)), Color(INK, 0.85))
		draw_rect(Rect2(at + Vector2(-32, 38), Vector2(64.0 * world.siege.builder.done, 5)), YELLOW)
	if title:
		return
	# From here on, places are measured on the screen
	draw_set_transform(Vector2.ZERO)
	if playing:
		_draw_arrows(look)
		_draw_thumbs()
		if world.level:
			_draw_level_score()
		elif world.duel:
			_draw_duel_score()
		else:
			_draw_score()
		_draw_hint()


func _plain() -> void:
	draw_set_transform(_origin * zoom, 0.0, Vector2.ONE * zoom)


func _put(pic: String, at: Vector2, ang := 0.0, tint := Color.WHITE, stretch := Vector2.ONE) -> void:
	var t: Texture2D = _art[pic]
	draw_set_transform((_origin + at) * zoom, ang, stretch * zoom / SCALE)
	draw_texture(t, -t.get_size() / 2.0, Color(0, 0, 0, tint.a) if tint == SHADE else tint)


func _draw_craft(c: World.Craft) -> void:
	if c == world.you and c.safe > 0.0 and floori(c.safe * 12.0) % 2 != 0 and world.time > 1.6:
		return
	var lean := Vector2(1.0 - absf(c.bank) * 0.14, 1.0)
	var ang := c.aim + c.bank * 0.1
	_put(c.type, c.pos, ang, Color(3, 3, 3) if c.flash > 0.0 else Color.WHITE, lean)
	draw_set_transform((_origin + c.pos) * zoom, ang, lean * zoom)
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


func _robot_shown(r: Robot) -> bool:
	return title or not world.robot_hidden(r) or world.spots_robot(world.you, r)


func _draw_robot(r: Robot) -> void:
	var big := Vector2.ONE * r.size
	var paint: Color = r.kind.get("tint", Color.WHITE)
	# The shadow of the body falls on the ground, away from the feet
	_put("hull", r.pos + Vector2(20, 32) * r.size, r.heading, SHADE, big * 1.05)
	for i in 4:
		var l := r.legs[i]
		var up := sin(l.swing * PI) if l.swing < 1.0 else 0.0
		_put("foot", l.foot + Vector2(3, 5) * (1.0 + up * 2.0), r.heading, SHADE, big)
		_put("foot", l.foot, r.heading, paint, big * (1.0 + up * 0.12))
	for i in 4:
		var foot := r.legs[i].foot
		var hip := r.pos + Robot.HIPS[i].rotated(r.heading) * r.size
		var out := (foot - r.pos).normalized()
		var knee := hip.lerp(foot, 0.52) + out * 12.0 * r.size
		_limb("shin", foot, knee, 36.0, r.size, paint)
		_limb("thigh", hip, knee, 34.0, r.size, paint)
	var tint := Color(1.7, 1.7, 1.7) if r.flash > 0.0 else paint
	_put("hull", r.pos, r.heading, tint, big)
	var heat := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 130.0)
	draw_set_transform((_origin + r.pos) * zoom, r.heading, big * zoom)
	draw_circle(Vector2(0, 26), 15.0 + 3.0 * heat, Color(1.0, 0.62, 0.15, 0.16 + 0.12 * heat))
	if r.aiming > 0.0:
		_plain()
		var k := 1.0 - r.aiming / r.aim_time
		var far: float = r.kind.get("reach", 330.0)
		for side: float in [-14.5, 14.5]:
			var from := r.pos + Vector2(side, -42).rotated(r.guns) * r.size
			var long := _clear_run(from, Vector2.UP.rotated(r.guns), far) if world.level else far
			draw_line(from, from + Vector2.UP.rotated(r.guns) * long, Color(RED, 0.25 + 0.6 * k), 1.5 + 3.0 * k, true)
	_put("turret", r.pos + Vector2(4, 7), r.guns, SHADE, big)
	_put("turret", r.pos, r.guns, tint, big)


## A robot that hunts you. The red lights on the ground are where one that only fires sideways can hit you.
func _draw_machine(r: Machine) -> void:
	_plain()
	var pic: String = r.kind.art
	var k := r.radius / 34.0
	if r.kind.has("arcs"):
		for a: float in r.kind.arcs:
			var fan := PackedVector2Array([r.pos])
			var paint := PackedColorArray([Color(RED, 0.34 if r.act != "" else 0.18)])
			for n in 9:
				fan.append(r.pos + Vector2.UP.rotated(r.heading + deg_to_rad(a) + lerpf(-r.kind.wide, r.kind.wide, n / 8.0)) * (130.0 + 140.0 * k))
				paint.append(Color(RED, 0.0))
			draw_polygon(fan, paint)
	_put(pic, r.pos + Vector2(16, 26) * k, r.heading, SHADE)
	for l in r.legs:
		var up := sin(l.swing * PI) if l.swing < 1.0 else 0.0
		_put("claw", l.foot + Vector2(3, 5) * k * (1.0 + up * 2.0), (l.foot - r.pos).angle() + PI / 2.0, SHADE, Vector2.ONE * k * 0.7)
		_put("claw", l.foot, (l.foot - r.pos).angle() + PI / 2.0, Color.WHITE, Vector2.ONE * k * 0.7 * (1.0 + up * 0.15))
	for i in r.legs.size():
		var foot := r.legs[i].foot
		var out := r.home(i).rotated(r.heading)
		var hip := r.pos + out * 0.5
		var knee := hip.lerp(foot, 0.55) + out.normalized() * 6.0 * k
		_limb("shin", foot, knee, 36.0, k * 0.6)
		_limb("thigh", hip, knee, 34.0, k * 0.6)
	var tint := Color(1.7, 1.7, 1.7) if r.flash > 0.0 else Color.WHITE
	_put(pic, r.pos, r.heading, tint)
	if r.act == "ram" and r.time > Machine.CHARGE and playing:
		_puff("dust", r.pos + Vector2(randf_range(-0.7, 0.7), 1.0).rotated(r.heading) * r.radius, Vector2.ZERO, 11.0 * k + 5.0, 0.5)
	if r.dazed > 0.0:
		_plain()
		for n in 3:
			draw_circle(r.pos + Vector2.from_angle(r.dazed * 5.0 + n * TAU / 3.0) * r.radius * 0.6, 4.0, YELLOW, true, -1, true)
		if playing and randf() < 0.3:
			_puff("smoke", r.pos, Vector2(randf() - 0.5, randf() - 0.5) * 30.0, 8.0 * k + 3.0, 0.6)
	if r.act == "beam":
		_plain()
		var on := Vector2.UP.rotated(r.guns)
		var from := r.pos + on * r.radius
		if r.beam > 0.0:
			var wide := 9.0 + 2.0 * sin(Time.get_ticks_msec() / 40.0)
			draw_line(from, from + on * r.beam, Color(RED, 0.35), wide * 2.4, true)
			draw_line(from, from + on * r.beam, RED, wide, true)
			draw_line(from, from + on * r.beam, Color("ffe3c0"), wide * 0.4, true)
			draw_circle(from + on * r.beam, wide * 1.3, Color("ffe3c0"), true, -1, true)
		else:
			draw_line(from, from + on * world.clear_run(from, on, r.kind.reach), Color(RED, 0.3 + 0.5 * r.time / Machine.WARM), 2.0, true)
	if r.kind.has("gun"):
		_put(r.kind.gun, r.pos + Vector2(4, 7) * k, r.guns, SHADE)
		_put(r.kind.gun, r.pos, r.guns, tint)


## The Overseer. The red light on the ground is where it can fire.
func _draw_walker(r: Walker) -> void:
	_plain()
	var fan := PackedVector2Array([r.pos])
	var paint := PackedColorArray([Color(RED, 0.34 if r.busy else 0.2)])
	for k in 13:
		fan.append(r.pos + Vector2.UP.rotated(r.heading + lerpf(-Walker.FACE, Walker.FACE, k / 12.0)) * 270.0)
		paint.append(Color(RED, 0.0))
	draw_polygon(fan, paint)
	var big := Vector2.ONE * r.size
	var body := big * 0.78         # seen from above, the legs reach out from under it
	_put("hips", r.pos + Vector2(24, 38) * r.size, r.heading, SHADE, body)
	_put("overseer", r.pos + Vector2(24, 38) * r.size, r.guns, SHADE, body)
	for l in r.legs:
		var up := sin(l.swing * PI) if l.swing < 1.0 else 0.0
		_put("claw", l.foot + Vector2(3, 5) * (1.0 + up * 2.5), r.heading, SHADE, big)
		_put("claw", l.foot, r.heading, Color.WHITE, big * (1.0 + up * 0.15))
	for i in 2:   # the knees point backward, like a bird's
		var foot := r.legs[i].foot
		var hip := r.pos + Vector2(-Walker.HIP if i == 0 else Walker.HIP, 4).rotated(r.heading) * r.size
		var knee := hip.lerp(foot, 0.5) + Vector2(-9 if i == 0 else 9, 17).rotated(r.heading) * r.size
		_limb("shin", foot, knee, 36.0, r.size * 0.8)
		_limb("thigh", hip, knee, 34.0, r.size * 0.8)
	var tint := Color(1.7, 1.7, 1.7) if r.flash > 0.0 else Color.WHITE
	_put("hips", r.pos, r.heading, tint, body)
	var heat := 0.5 + 0.5 * sin(Time.get_ticks_msec() / 130.0)
	draw_set_transform((_origin + r.pos) * zoom, r.heading, body * zoom)
	draw_circle(Vector2(0, 30), 12.0 + 3.0 * heat, Color(1.0, 0.62, 0.15, 0.2 + 0.12 * heat))
	_put("overseer", r.pos + Vector2(4, 7), r.guns, SHADE, body)
	_put("overseer", r.pos, r.guns, tint, body)


## You can't see an opponent that is hiding.
func _shown(c: World.Craft) -> bool:
	return c == world.you or not world.hidden(c) or world.spots(world.you, c) or world.won or world.lost


## The red beam of a drone that is taking aim. It stops at the first wall.
func _draw_beam(c: World.Craft) -> void:
	_plain()
	var on := Vector2.UP.rotated(c.aim)
	var from: Vector2 = c.pos + on * c.kind.nose
	var long := _clear_run(from, on, c.kind.reach)
	var k: float = c.charge / c.kind.charge
	draw_line(from, from + on * long, Color(RED, 0.25 + 0.65 * k), 1.5 + 3.5 * k, true)


## How far something can fly this way before it meets a wall
func _clear_run(from: Vector2, on: Vector2, most: float) -> float:
	var long := 0.0
	while long < most and not world.walls.any(func(w: Rect2) -> bool: return w.has_point(from + on * long)):
		long += 14.0
	return long


## Where a lobbed shot will land, and the shot on its way: it gets bigger as it rises.
func _draw_lob(l: World.Lob) -> void:
	_plain()
	var k := l.age / l.flight
	draw_circle(l.to, l.r, Color(RED, 0.1 + 0.16 * k), true, -1, true)
	draw_arc(l.to, l.r, 0, TAU, 48, Color(RED, 0.85), 2.5, true)
	draw_circle(l.to, l.r * k, Color(RED, 0.16), true, -1, true)
	var at := l.from.lerp(l.to, k)
	var up := sin(k * PI)
	draw_circle(at + Vector2(14, 22) * (0.3 + up), 8.0, SHADE, true, -1, true)
	var big := 8.0 + 9.0 * up
	draw_circle(at, big + 3.0, Color("5a0d0a"), true, -1, true)
	draw_circle(at, big, RED, true, -1, true)
	draw_circle(at, big * 0.5, Color("ffe3c0"), true, -1, true)


func _draw_shield(c: World.Craft) -> void:
	_plain()
	var fade := 1.0 if c.shield > 0.8 or fmod(c.shield, 0.2) < 0.12 else 0.35   # it flickers before it ends
	var r: float = c.kind.r + 15.0
	draw_circle(c.pos, r, Color(0.45, 0.8, 1.0, 0.2 * fade), true, -1, true)
	draw_arc(c.pos, r, 0, TAU, 40, Color(0.6, 0.9, 1.0, 0.9 * fade), 3.0, true)


## A Hound on its run leaves fire behind it.
func _draw_rush(c: World.Craft) -> void:
	_plain()
	var back := Vector2.DOWN.rotated(c.aim)
	for side: float in [-4.4, 4.4]:
		var from := c.pos + Vector2(side, 17).rotated(c.aim)
		draw_line(from, from + back * randf_range(14.0, 30.0), Color(1.0, 0.6, 0.15, 0.85), 5.0, true)


func _draw_mending(c: World.Craft) -> void:
	_plain()
	var glow := 0.55 + 0.25 * sin(Time.get_ticks_msec() / 90.0)
	draw_line(c.pos, c.mending.pos, Color(0.35, 1.0, 0.6, glow * 0.5), 7.0, true)
	draw_line(c.pos, c.mending.pos, Color(0.8, 1.0, 0.88, glow), 2.0, true)
	draw_arc(c.mending.pos, c.mending.kind.r + 8.0, 0, TAU, 32, Color(0.35, 1.0, 0.6, glow), 2.5, true)


## Stretch a leg picture between two joints.
func _limb(pic: String, a: Vector2, b: Vector2, long: float, big := 1.0, tint := Color.WHITE) -> void:
	_put(pic, (a + b) / 2.0, (b - a).angle() - PI / 2.0, tint, Vector2(big, maxf(0.35 * big, a.distance_to(b) / long)))


func _draw_shots() -> void:
	_plain()
	for s in world.shots:
		if s.team == world.you.team:
			draw_line(s.pos, s.pos - s.vel * 0.022, Color("fff0a8"), 3.0)
		else:   # enemy fire is slow, round and bright, so that it can be dodged
			var r := 6.5 if s.by == "robot" else 5.5
			if world.duel:
				r = 4.0 + sqrt(s.power) * 0.7
				draw_line(s.pos, s.pos - s.vel * 0.05, Color(RED, 0.45), r * 1.4)
			draw_circle(s.pos, r + 2.5, Color("5a0d0a"), true, -1, true)
			draw_circle(s.pos, r, RED, true, -1, true)
			draw_circle(s.pos, r * 0.5, Color("ffe3c0"), true, -1, true)


func _draw_wall_shadow(w: Rect2, look := "") -> void:
	_plain()
	var d := Vector2(24, 38) * (0.6 if w.get_area() < 7000.0 else 1.0)
	if look != "":
		d = Vector2(24, 38) * {"tower": 1.3, "house": 0.8, "mesa": 1.0, "boulder": 0.55, "scrap": 0.55, "ice": 0.6, "container": 0.6, "neon": 0.5}.get(look, 0.28)
	if look in ["mesa", "boulder", "scrap", "ice"]:
		draw_colored_polygon(_rocky(w, d * 0.6, 1.0), SHADE)
		return
	draw_colored_polygon(PackedVector2Array([w.position, Vector2(w.end.x, w.position.y), Vector2(w.end.x, w.position.y) + d, w.end + d, Vector2(w.position.x, w.end.y) + d, Vector2(w.position.x, w.end.y)]), SHADE)


## Buildings lean away from the middle of the screen, which makes them look tall.
func _draw_wall(i: int, look: Vector2) -> void:
	_plain()
	var w := world.walls[i]
	var tower := world.blocks[i].look == "tower"
	var low := world.blocks[i].look == "container" or w.get_area() < 7000.0   # small ones are shipping containers and tanks
	var lean := _lean(w.get_center(), look, 0.07 if low else 0.18 if tower else 0.13, 22.0 if low else 60.0 if tower else 44.0)
	var roof := Rect2(w.position + lean, w.size).grow(1.0 if low else 4.0)
	if world.siege:                # the others keep their color when a wall of the base falls
		i = int(w.position.x + w.position.y) / 10
	var paint: Color = [Color("c8612f"), Color("2f8f93"), Color("d0a33a")][i % 3] if low else TOWERS[i % 4] if tower else WALLS[i % 4]
	var a := [w.position, Vector2(w.end.x, w.position.y), w.end, Vector2(w.position.x, w.end.y)]
	var b := [roof.position, Vector2(roof.end.x, roof.position.y), roof.end, Vector2(roof.position.x, roof.end.y)]
	for k in 4:
		var n := (k + 1) % 4
		var out := Vector2([0, 1, 0, -1][k], [-1, 0, 1, 0][k])
		if out.dot(lean) >= -0.5:   # this side faces away
			continue
		_facet([a[k], a[n], b[n], b[k]], paint.darkened(0.3 if k in [0, 3] else 0.5))
		if not low:
			var rows := 6 if tower else 3
			for row in rows:
				var q := (row + 0.7) / (rows + 0.6)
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


## How far the top of something tall is shifted at this place on the screen
func _lean(at: Vector2, look: Vector2, tall: float, most: float) -> Vector2:
	return ((at - look - Vector2(size.x / 2.0, size.y * 0.44) / zoom) * tall).limit_length(most)


func _draw_block(i: int, look: Vector2) -> void:
	var b := world.blocks[i]
	var w := b.rect
	var pick := int(w.position.x * 3.0 + w.position.y) / 10   # keeps its color when another block breaks
	_plain()
	match b.look:
		"house": _draw_house(w, look, ROOFS[pick % 4])
		"mesa": _draw_rock(w, look, 0.13, 40.0, [Color("8f4a2c"), Color("b4633a"), Color("9c5230"), Color("cd7c4a"), Color("e09a62")])
		"boulder": _draw_rock(w, look, 0.05, 15.0, [Color("565d50"), Color("747b6c"), Color("8f9684")])
		"scrap": _draw_scrap(w, look)
		"ice": _draw_rock(w, look, 0.08, 24.0, [Color("5d8aa6"), Color("8fbcd2"), Color("c4e2ee"), Color("eef8fb")])
		"log": _draw_slab(w, look, 0.04, Color("6f4d2f"), Color("8d6641"), 1)
		"hedge": _draw_slab(w, look, 0.05, Color("2f5c2a"), Color("4c8a3c"), 2)
		"fence": _draw_slab(w, look, 0.045, Color("8d6640"), Color("d9b07a"), 3)
		"neon": _draw_slab(w, look, 0.05, Color("1f5563"), Color("22333f"), 4)
		"gate": _draw_slab(w, look, 0.035, Color("8a2a20"), Color("ff4a33"), 5)
		"car": _draw_car(w, CARS[pick % 4])
		"rampart": _draw_rampart(b, look)
		_: _draw_wall(i, look)
	if b.flash > 0.0:
		draw_rect(w, Color(1, 1, 1, 0.5))


## A wall of the base: thick plates with a yellow and black edge, and cracks where you hit it. While the turrets
## protect it, a blue light runs along it.
func _draw_rampart(b: World.Block, look: Vector2) -> void:
	var w := b.rect
	var lift := _lean(w.get_center(), look, 0.08, 24.0)
	var roof := Rect2(w.position + lift, w.size)
	var a := [w.position, Vector2(w.end.x, w.position.y), w.end, Vector2(w.position.x, w.end.y)]
	for k in 4:
		var n := (k + 1) % 4
		if Vector2([0, 1, 0, -1][k], [-1, 0, 1, 0][k]).dot(lift) < -0.3:
			draw_colored_polygon(PackedVector2Array([a[k], a[n], a[n] + lift, a[k] + lift]), Color("3a2a30"))
	draw_rect(roof, Color("6d5a64"))
	var plates := roundi(w.size.x / 46.0)
	for i in plates:
		var plate := Rect2(roof.position + Vector2(w.size.x * i / plates, 0), Vector2(w.size.x / plates, w.size.y)).grow(-3.0)
		draw_rect(plate, Color("867079") if i % 2 else Color("7b6670"))
		for y: float in [plate.position.y + 6.0, plate.end.y - 6.0]:
			draw_circle(Vector2(plate.position.x + 6.0, y), 2.0, INK, true, -1, true)
	for i in int(w.size.x / 12.0):
		draw_rect(Rect2(roof.position.x + i * 12.0, roof.end.y - 7.0, 12.0, 7.0), YELLOW if i % 2 else INK)
	var hurt := 1.0 - float(b.hp) / b.full
	for i in int(hurt * 14.0):
		var at := roof.position + Vector2(fmod(i * 0.618 + 0.2, 1.0) * w.size.x, w.size.y * (0.3 + 0.45 * fmod(i * 0.37, 1.0)))
		draw_polyline(PackedVector2Array([at + Vector2(-13, -8), at, at + Vector2(5, 9), at + Vector2(16, 5)]), INK, 3.0, true)
	if b.locked:
		draw_rect(roof.grow(4.0), Color(CYAN, 0.14))
		draw_rect(roof.grow(4.0), Color(CYAN, 0.75), false, 3.0)
	elif not title:
		_bar(Vector2(w.get_center().x - 45.0, w.end.y + 12.0), 90.0, float(b.hp) / b.full)


## Something long and low: a log, a hedge, a fence, or a wall of the maze
func _draw_slab(w: Rect2, look: Vector2, tall: float, side: Color, top_color: Color, kind: int) -> void:
	var lift := _lean(w.get_center(), look, tall, 14.0)
	var roof := Rect2(w.position + lift, w.size)
	var a := [w.position, Vector2(w.end.x, w.position.y), w.end, Vector2(w.position.x, w.end.y)]
	for k in 4:
		var n := (k + 1) % 4
		if Vector2([0, 1, 0, -1][k], [-1, 0, 1, 0][k]).dot(lift) < -0.3:
			draw_colored_polygon(PackedVector2Array([a[k], a[n], a[n] + lift, a[k] + lift]), side)
	draw_rect(roof, top_color)
	var along := w.size.x >= w.size.y
	var long := maxf(w.size.x, w.size.y)
	var wide := minf(w.size.x, w.size.y)
	var at := func(l: float, m: float) -> Vector2: return roof.position + (Vector2(l, m) if along else Vector2(m, l))
	match kind:
		1:   # bark, and rings at both ends
			for m: float in [0.2, 0.42, 0.66, 0.84]:
				draw_line(at.call(4, wide * m), at.call(long - 4, wide * m), side, 2.0)
			for l: float in [5.0, long - 5.0]:
				draw_circle(at.call(l, wide / 2.0), wide * 0.42, Color("d8b382"), true, -1, true)
				draw_arc(at.call(l, wide / 2.0), wide * 0.22, 0, TAU, 20, side, 1.5, true)
		2:
			for l in range(6, int(long), 13):
				draw_circle(at.call(l, wide * (0.3 + 0.4 * float(l % 2))), wide * 0.34, Color("67a84c") if l % 3 else Color("3d7631"), true, -1, true)
		3:
			for l in range(0, int(long), 11):
				draw_line(at.call(l, 0), at.call(l, wide), side, 2.0)
		4:   # a glowing edge, like the walls in the oldest arcade games
			draw_rect(roof.grow(2.0), Color(_neon, 0.25), false, 5.0)
			draw_rect(roof, _neon, false, 2.0)
			return
		5:
			for l in range(4, int(long), 16):
				draw_line(at.call(l, 0), at.call(minf(l + 10, long), wide), Color("ffd257"), 4.0)
	draw_rect(roof, INK, false, 1.5)


func _draw_gate(g: World.Block) -> void:
	_plain()
	if g.warn and fmod(world.time, 0.25) < 0.14:
		draw_rect(g.rect, Color(RED, 0.6))
	draw_rect(g.rect, Color(RED if g.shut or g.warn else Color("6ff0a0"), 0.8), false, 2.0)


func _draw_car(w: Rect2, paint: Color) -> void:
	var long := w.size.y > w.size.x
	draw_set_transform((_origin + w.get_center()) * zoom, 0.0 if long else PI / 2.0, Vector2.ONE * zoom)
	var h := maxf(w.size.x, w.size.y)
	var n := minf(w.size.x, w.size.y)
	var body := StyleBoxFlat.new()
	body.bg_color = paint
	body.set_corner_radius_all(9)
	body.set_border_width_all(2)
	body.border_color = paint.darkened(0.5)
	draw_style_box(body, Rect2(-n / 2.0, -h / 2.0, n, h))
	draw_rect(Rect2(-n * 0.36, -h * 0.24, n * 0.72, h * 0.15), Color("25323c"))
	draw_rect(Rect2(-n * 0.36, h * 0.2, n * 0.72, h * 0.11), Color("25323c"))
	draw_rect(Rect2(-n * 0.34, -h * 0.08, n * 0.68, h * 0.27), paint.lightened(0.2))
	for x: float in [-n * 0.34, n * 0.14]:
		draw_rect(Rect2(x, -h * 0.48, n * 0.2, 3), Color("fff3b8"))
		draw_rect(Rect2(x, h * 0.45, n * 0.2, 3), RED)
	_plain()


## A roof with four slopes that meet in a ridge
func _draw_house(w: Rect2, look: Vector2, paint: Color) -> void:
	var lift := _lean(w.get_center(), look, 0.1, 30.0)
	var a := [w.position, Vector2(w.end.x, w.position.y), w.end, Vector2(w.position.x, w.end.y)]
	var eaves := Rect2(w.position + lift * 0.55, w.size).grow(6.0)
	var e := [eaves.position, Vector2(eaves.end.x, eaves.position.y), eaves.end, Vector2(eaves.position.x, eaves.end.y)]
	for k in 4:
		var n := (k + 1) % 4
		if Vector2([0, 1, 0, -1][k], [-1, 0, 1, 0][k]).dot(lift) < -0.5:
			_facet([a[k], a[n], e[n], e[k]], Color("d9cfb8").darkened(0.1 if k in [0, 3] else 0.35))
	var half := minf(w.size.x, w.size.y) / 2.0
	var along := w.size.x >= w.size.y
	var ridge := Vector2(w.size.x / 2.0 - half * 0.8, 0) if along else Vector2(0, w.size.y / 2.0 - half * 0.8)
	var p := w.get_center() + lift - ridge
	var q := w.get_center() + lift + ridge
	if along:
		_facet([e[0], e[1], q, p], paint.lightened(0.2))
		_facet([e[2], e[3], p, q], paint.darkened(0.22))
		_facet([e[3], e[0], p], paint.lightened(0.05))
		_facet([e[1], e[2], q], paint.darkened(0.1))
	else:
		_facet([e[3], e[0], p, q], paint.lightened(0.2))
		_facet([e[1], e[2], q, p], paint.darkened(0.22))
		_facet([e[0], e[1], p], paint.lightened(0.05))
		_facet([e[2], e[3], q], paint.darkened(0.1))
	var rows := int(half / 11.0)
	for k in range(1, rows):   # rows of shingles
		var t := float(k) / rows
		var ring := PackedVector2Array([e[0].lerp(p, t), e[1].lerp(q if along else p, t), e[2].lerp(q, t), e[3].lerp(p if along else q, t), e[0].lerp(p, t)])
		draw_polyline(ring, Color(0, 0, 0, 0.12), 1.5)
	for k in 4:
		draw_line(e[k], [p, q, q, p][k] if along else [p, p, q, q][k], Color(0, 0, 0, 0.25), 2.0, true)
	draw_line(p, q, paint.lightened(0.45), 3.5, true)
	var pot := Rect2(p.lerp(q, 0.8) + Vector2(-8, -20) + lift * 0.2, Vector2(15, 15))
	draw_rect(pot, Color("8b4a3a"))
	draw_rect(pot.grow(-4.0), INK)
	draw_rect(eaves, INK, false, 1.5)


## A flat side of a roof. It is drawn as triangles, because a side seen from its edge has no area to fill.
func _facet(p: Array, paint: Color) -> void:
	for k in range(2, p.size()):
		draw_primitive([p[0], p[k - 1], p[k]], [paint, paint, paint], [])


## An uneven outline that fills this space. The same place always gives the same shape.
func _rocky(w: Rect2, shift: Vector2, shrink: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in 18:
		var t := TAU * k / 18.0
		var d := Vector2(signf(cos(t)) * sqrt(absf(cos(t))), signf(sin(t)) * sqrt(absf(sin(t))))
		var bump := 0.97 + 0.055 * sin(k * 2.3 + w.position.x) + 0.03 * sin(k * 5.1 + w.position.y)
		out.append(w.get_center() + shift + d * w.size / 2.0 * bump * shrink)
	return out


func _draw_rock(w: Rect2, look: Vector2, tall: float, most: float, bands: Array) -> void:
	var lift := _lean(w.get_center(), look, tall, most)
	for k in bands.size():
		var t := float(k) / (bands.size() - 1)
		draw_colored_polygon(_rocky(w, lift * t, 1.02 - 0.2 * t), bands[k])
	var top_edge := _rocky(w, lift, 0.82)
	top_edge.append(top_edge[0])
	draw_polyline(top_edge, Color(1, 0.95, 0.85, 0.35), 2.0, true)
	for k: int in [2, 8, 13]:
		draw_line(top_edge[k], top_edge[k].lerp(w.get_center() + lift, 0.45), Color(0, 0, 0, 0.18), 2.0, true)


## A heap of plates, wheels and pipes. The same heap always looks the same.
func _draw_scrap(w: Rect2, look: Vector2) -> void:
	_draw_rock(w, look, 0.05, 14.0, [Color("35281f"), Color("4d382b"), Color("634a38")])
	var dice := RandomNumberGenerator.new()
	dice.seed = int(w.position.x * 31.0 + w.position.y)
	var paints := [Color("8a4b2c"), Color("6f7a80"), Color("a8673a"), Color("4f5a62"), Color("b58a2e"), Color("7d3f2a"), Color("3f7f83")]
	for k in 26:
		var t := k / 25.0         # the last pieces lie on top, near the middle
		var room := w.size * (0.41 - 0.2 * t)
		var at := w.get_center() + Vector2(dice.randf_range(-room.x, room.x), dice.randf_range(-room.y, room.y)) + _lean(w.get_center(), look, 0.04 + 0.06 * t, 12.0 + 12.0 * t)
		var turn := dice.randf() * TAU
		var paint: Color = paints[dice.randi() % paints.size()]
		if k % 6 == 5:            # a wheel
			var r := dice.randf_range(8.0, 12.0)
			draw_circle(at + Vector2(2, 4), r, Color(0, 0, 0, 0.35), true, -1, true)
			draw_circle(at, r, Color("23262a"), true, -1, true)
			draw_circle(at, r * 0.5, Color("8d969c"), true, -1, true)
		elif k % 6 == 2:          # a pipe
			var half := Vector2.from_angle(turn) * dice.randf_range(15.0, 25.0)
			draw_line(at - half + Vector2(2, 4), at + half + Vector2(2, 4), Color(0, 0, 0, 0.35), 7.0, true)
			draw_line(at - half, at + half, paint.darkened(0.25), 7.0, true)
			draw_line(at - half, at + half, paint.lightened(0.2), 2.5, true)
		else:
			var side := Vector2.from_angle(turn) * dice.randf_range(12.0, 22.0)
			var up := side.orthogonal().normalized() * dice.randf_range(8.0, 15.0)
			var plate := PackedVector2Array([at - side - up, at + side - up * 0.8, at + side * 0.9 + up, at - side + up])
			draw_colored_polygon(Transform2D(0.0, Vector2(2, 4)) * plate, Color(0, 0, 0, 0.35))
			draw_colored_polygon(plate, paint)
			plate.append(plate[0])
			draw_polyline(plate, paint.lightened(0.3), 1.5, true)


## Something to hide under. It turns thin while you are inside, so that you can see yourself.
func _draw_cover(v: World.Cover, look: Vector2) -> void:
	var inside := not title and v.pos.distance_to(world.you.pos) < v.r + 14.0
	var time := 0.0 if calm else Time.get_ticks_msec() / 1000.0
	match v.look:
		"tree", "pine":
			var big := Vector2.ONE * v.r / 86.0
			var ang := v.pos.x * 0.37 + sin(time * 0.8 + v.pos.x) * 0.02
			if not inside:
				_put(v.look, v.pos + Vector2(12, 19), ang, SHADE, big)
			_put(v.look, v.pos + _lean(v.pos, look, 0.06, 18.0), ang, Color(1, 1, 1, 0.42 if inside else 1.0), big)
		"steam", "dust":
			_plain()
			var steam := v.look == "steam"
			var tint := Color("eef3f5") if steam else Color("d9a066")
			var n := 11 if steam else 26
			for k in n:   # puffs that turn slowly around the middle
				var t := k * 2.4 + time * (0.25 if steam else 0.5)
				var out := sqrt((k + 0.5) / n)
				var r := v.r * (0.42 if steam else 0.3) * (1.0 + 0.12 * sin(time * 1.3 + k))
				var at := v.pos + Vector2.from_angle(t) * (v.r - r * 0.6) * out
				var shade := tint.darkened(0.05 * float(k % 4))
				draw_circle(at, r, Color(shade, 0.13 if inside else 0.5), true, -1, true)
	if inside:
		_plain()
		draw_arc(v.pos, v.r, 0, TAU, 48, Color(1, 1, 1, 0.35), 2.0, true)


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
		var seen := (at - look) * zoom
		if Rect2(0, top + 40.0, size.x, size.y - top - 140.0).has_point(seen):
			return
		var to := seen - middle
		var k := minf(area.size.x / 2.0 / maxf(0.01, absf(to.x)), area.size.y / 2.0 / maxf(0.01, absf(to.y)))
		var tip := middle + to * k
		var way := to.normalized()
		var wing := way.orthogonal() * n * 0.62
		var shape := PackedVector2Array([tip + way * n * 0.8, tip - way * n * 0.8 + wing, tip - way * n * 0.4, tip - way * n * 0.8 - wing])
		draw_colored_polygon(shape, col)
		shape.append(shape[0])
		draw_polyline(shape, INK, 2.0, true)
	if world.siege:
		for at in world.siege.goals(world):
			point.call(at, 22.0, YELLOW)
	for r in world.robots:
		if r.hp > 0 and not world.robot_hidden(r) and (world.siege == null or r in world.bosses):
			if world.level or not world.duel:
				point.call(r.pos, 22.0, YELLOW)
	for at in world.repairs:
		point.call(at, 16.0, Color("6ff0a0"))
	if world.level:   # where the radar last found each of them
		for c in world.crafts:
			if c != world.you and c.hp > 0 and c.seen_age < 3.0:
				point.call(c.seen, 19.0 if c in world.bosses else 12.0, Color(RED, clampf(3.0 - c.seen_age, 0.0, 1.0)))
		return
	if world.duel:   # where the radar last found your opponent
		if world.you.known_age < 3.0:
			point.call(world.you.known, 17.0, Color(RED, clampf(3.0 - world.you.known_age, 0.0, 1.0)))
		return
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


## Both drones' health and kills, and big words between rounds
func _draw_duel_score() -> void:
	var foe := duel.foe
	var wide := (size.x - 92.0) / 2.0
	for i in 2:
		var c: Object = [world.you, foe][i]
		var at := Vector2(14.0 + i * (wide + 10.0), top + 14.0)
		var k := clampf(float(c.hp) / c.full, 0.0, 1.0)
		var paint := CYAN if i == 0 else Color("ff6a4d")
		_text("YOU" if i == 0 else String(foe.kind.name).to_upper(), at + Vector2(0, 13), 15, 1.0, HORIZONTAL_ALIGNMENT_LEFT)
		for n in Duel.KILLS:
			var pip := at + Vector2(wide - 9.0 - n * 19.0, 8.0)
			draw_circle(pip, 7.5, Color(INK, 0.85), true, -1, true)
			draw_arc(pip, 6.5, 0, TAU, 20, Color.WHITE, 1.5, true)
			if n < (duel.yours if i == 0 else duel.theirs):
				draw_circle(pip, 4.5, YELLOW, true, -1, true)
		draw_rect(Rect2(at + Vector2(0, 20), Vector2(wide, 13)), Color(INK, 0.85))
		if c.hp > 0:
			draw_rect(Rect2(at + Vector2(2, 22), Vector2(maxf(3.0, (wide - 4.0) * k), 9)), RED if k <= 0.25 else paint)
	_draw_banner()


## Your health, and either the boss's or what is left of this wave
func _draw_level_score() -> void:
	var wide := (size.x - 92.0) / 2.0
	var bar := func(c: Object, name_: String, at: Vector2, paint: Color) -> void:
		_text(name_, at + Vector2(0, 13), 15, 1.0, HORIZONTAL_ALIGNMENT_LEFT)
		draw_rect(Rect2(at + Vector2(0, 20), Vector2(wide, 13)), Color(INK, 0.85))
		var k := clampf(float(c.hp) / c.full, 0.0, 1.0)
		if c.hp > 0:
			draw_rect(Rect2(at + Vector2(2, 22), Vector2(maxf(3.0, (wide - 4.0) * k), 9)), RED if k <= 0.25 else paint)
	bar.call(world.you, "YOU", Vector2(14, top + 14), CYAN)
	var at := Vector2(24.0 + wide, top + 14.0)
	var up := world.bosses.filter(func(b: Object) -> bool: return b.hp > 0)
	for i: int in up.size():
		bar.call(up[i], String(up[i].kind.name).to_upper(), at + Vector2(0, 34 * i), Color("ff6a4d"))
	if up.is_empty() and world.siege:
		_text(world.siege.short(), at + Vector2(0, 13), 15, 1.0, HORIZONTAL_ALIGNMENT_LEFT)
		_text(world.siege.left(world), at + Vector2(0, 32), 14, 0.9, HORIZONTAL_ALIGNMENT_LEFT)
	elif up.is_empty():
		_text("WAVE %d OF %d" % [maxi(1, world.wave), world.waves_in_all()], at + Vector2(0, 13), 15, 1.0, HORIZONTAL_ALIGNMENT_LEFT)
		var left: Array[String] = []
		if world.foes_left() > 0:
			left.append("Drones %d" % world.foes_left())
		if world.robots_left() > 0:
			left.append("Robots %d" % world.robots_left())
		_text("   ".join(left), at + Vector2(0, 32), 14, 0.9, HORIZONTAL_ALIGNMENT_LEFT)
	_draw_banner()


func _draw_banner() -> void:
	if world.hidden(world.you) and not world.won and not world.lost:
		_text("HIDDEN", (world.you.pos + _origin) * zoom + Vector2(0, 42), 14)
	if banner != "":
		var big := 46
		while big > 20 and _font.get_string_size(banner, HORIZONTAL_ALIGNMENT_LEFT, -1, big).x > size.x - 24.0:
			big -= 2
		_text(banner, Vector2(size.x / 2.0, size.y * 0.33), big)
		_text(banner_small, Vector2(size.x / 2.0, size.y * 0.33 + 32.0), 18)


func _draw_hint() -> void:
	if _hint_age < 4.5:
		var alpha := clampf(minf(_hint_age * 5.0, (4.5 - _hint_age) * 2.0), 0.0, 1.0)
		var wide := minf(size.x - 40.0, 330.0)
		var tall := _font.get_multiline_string_size(_hint, HORIZONTAL_ALIGNMENT_CENTER, wide - 20.0, 16).y
		var down := 92.0 if world.bosses.size() > 1 else 74.0   # below the health of two bosses
		var box := Rect2((size.x - wide) / 2.0, top + down, wide, tall + 16.0)
		draw_rect(box, Color(INK, 0.8 * alpha))
		draw_multiline_string(_font, box.position + Vector2(10, 8.0 + _font.get_ascent(16)), _hint, HORIZONTAL_ALIGNMENT_CENTER, wide - 20.0, 16, -1, Color(1, 1, 1, alpha))


func _text(t: String, at: Vector2, n: int, alpha := 1.0, side := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	if side == HORIZONTAL_ALIGNMENT_CENTER:
		at.x -= _font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, n).x / 2.0
	draw_string_outline(_font, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, n, 5, Color(INK, 0.8 * alpha))
	draw_string(_font, at, t, HORIZONTAL_ALIGNMENT_LEFT, -1, n, Color(1, 1, 1, alpha))
